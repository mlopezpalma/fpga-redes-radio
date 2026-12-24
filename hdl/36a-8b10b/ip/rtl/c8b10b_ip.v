// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 36a-8b10b: la IP «Codificador y decodificador 8b/10b» sin bus: registros, flujos e interrupción alrededor del
// núcleo c8b10b. Los envoltorios c8b10b_axi, c8b10b_avalon y c8b10b_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module c8b10b_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [1:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [1:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    input  wire          s_cod_ent_valid,
    output wire          s_cod_ent_ready,
    input  wire [7:0]    s_cod_ent_data,
    input  wire          s_cod_ent_user,
    input  wire          s_dec_ent_valid,
    output wire          s_dec_ent_ready,
    input  wire [15:0]   s_dec_ent_data,
    output wire          m_cod_valid,
    input  wire          m_cod_ready,
    output wire [15:0]   m_cod_data,
    output wire          m_cod_user,
    output wire          m_dec_valid,
    input  wire          m_dec_ready,
    output wire [15:0]   m_dec_data,
    output wire [1:0]    m_dec_user,
    output wire          irq
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire n_ent_k;
    wire [7:0] n_ent_dato;
    wire n_cod_val;
    wire [9:0] n_cod;
    wire n_cod_rd;
    wire n_dec_ent_val;
    wire [9:0] n_dec_ent;
    wire n_dec_val;
    wire [7:0] n_dec_dato;
    wire n_dec_k;
    wire n_err_cod;
    wire n_err_disp;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h36A00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_err_cod;
    reg  c_estado_err_disp;
    wire [4:0] c_estado_ocup_cod;
    wire [4:0] c_estado_ocup_dec;
    wire rst_nucleo = rst;
    wire [4:0] f_cod_ocupacion;
    wire f_cod_desborde;
    wire [4:0] f_dec_ocupacion;
    wire f_dec_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_err_cod = n_err_cod;
    wire ps_c_estado_err_disp = n_err_disp;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_err_cod <= 1'd0;
            c_estado_err_disp <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_err_cod <= (c_estado_err_cod & ~((wr_en && wr_idx == 2'd2) ? wm[16] : 1'd0)) | ps_c_estado_err_cod;
            c_estado_err_disp <= (c_estado_err_disp & ~((wr_en && wr_idx == 2'd2) ? wm[17] : 1'd0)) | ps_c_estado_err_disp;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            2'd2: rd_data = {9'd0, c_estado_ocup_cod, c_estado_err_disp, c_estado_err_cod, 3'd0, c_estado_ocup_dec, 8'd0};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocup_cod = f_cod_ocupacion;
    assign c_estado_ocup_dec = f_dec_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada cod_ent
    assign s_cod_ent_ready = credito_cod_ent;
    assign n_ent_val = s_cod_ent_valid & s_cod_ent_ready;
    assign n_ent_dato = s_cod_ent_data[7:0];
    assign n_ent_k = s_cod_ent_user;
    // ---- flujo de entrada dec_ent
    assign s_dec_ent_ready = credito_dec_ent;
    assign n_dec_ent_val = s_dec_ent_valid & s_dec_ent_ready;
    assign n_dec_ent = s_dec_ent_data[9:0];
    // ---- flujo de salida cod
    wire [9:0] e_cod = n_cod;
    wire [15:0] d_cod = e_cod;
    wire [16:0] f_cod_din = {n_cod_rd, d_cod};
    wire [16:0] f_cod_dout;
    wire f_cod_llena, f_cod_vacia;
    assign f_cod_desborde = n_cod_val & f_cod_llena;
    c8b10b_fifo #(.W(17), .AW(4)) fifo_cod (
        .clk(clk), .rst(rst_nucleo), .push(n_cod_val), .din(f_cod_din), .full(f_cod_llena),
        .pop(m_cod_ready), .dout(f_cod_dout), .empty(f_cod_vacia), .count(f_cod_ocupacion));
    assign m_cod_valid = ~f_cod_vacia;
    assign m_cod_data = f_cod_dout[15:0];
    assign m_cod_user = f_cod_dout[16];
    // crédito: cada palabra aceptada en cod_ent saldrá por cod; en camino + en el FIFO < 16
    reg  [5:0] vuelo_cod;
    assign credito_cod_ent = ({1'b0, f_cod_ocupacion} + vuelo_cod) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_cod <= 6'd0;
        else vuelo_cod <= vuelo_cod + (s_cod_ent_valid & s_cod_ent_ready) - n_cod_val;
    // ---- flujo de salida dec
    wire [8:0] e_dec = {n_dec_k, n_dec_dato};
    wire [15:0] d_dec = e_dec;
    wire [17:0] f_dec_din = {{n_err_disp, n_err_cod}, d_dec};
    wire [17:0] f_dec_dout;
    wire f_dec_llena, f_dec_vacia;
    assign f_dec_desborde = n_dec_val & f_dec_llena;
    c8b10b_fifo #(.W(18), .AW(4)) fifo_dec (
        .clk(clk), .rst(rst_nucleo), .push(n_dec_val), .din(f_dec_din), .full(f_dec_llena),
        .pop(m_dec_ready), .dout(f_dec_dout), .empty(f_dec_vacia), .count(f_dec_ocupacion));
    assign m_dec_valid = ~f_dec_vacia;
    assign m_dec_data = f_dec_dout[15:0];
    assign m_dec_user = f_dec_dout[18-1:16];
    // crédito: cada palabra aceptada en dec_ent saldrá por dec; en camino + en el FIFO < 16
    reg  [5:0] vuelo_dec;
    assign credito_dec_ent = ({1'b0, f_dec_ocupacion} + vuelo_dec) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_dec <= 6'd0;
        else vuelo_dec <= vuelo_dec + (s_dec_ent_valid & s_dec_ent_ready) - n_dec_val;
    assign irq = (c_estado_err_cod & c_ctrl_irq_en) | (c_estado_err_disp & c_ctrl_irq_en);

    c8b10b nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent_k(n_ent_k),
        .ent_dato(n_ent_dato),
        .cod_val(n_cod_val),
        .cod(n_cod),
        .cod_rd(n_cod_rd),
        .dec_ent_val(n_dec_ent_val),
        .dec_ent(n_dec_ent),
        .dec_val(n_dec_val),
        .dec_dato(n_dec_dato),
        .dec_k(n_dec_k),
        .err_cod(n_err_cod),
        .err_disp(n_err_disp)
    );
endmodule
