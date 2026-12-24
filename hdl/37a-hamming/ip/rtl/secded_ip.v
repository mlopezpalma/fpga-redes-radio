// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 37a-hamming: la IP «Codificador y decodificador SECDED (72,64)» sin bus: registros, flujos e interrupción alrededor del
// núcleo secded. Los envoltorios secded_axi, secded_avalon y secded_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module secded_ip (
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
    input  wire          s_cod_valid,
    output wire          s_cod_ready,
    input  wire [63:0]   s_cod_data,
    input  wire          s_rec_valid,
    output wire          s_rec_ready,
    input  wire [71:0]   s_rec_data,
    output wire          m_pal_valid,
    input  wire          m_pal_ready,
    output wire [71:0]   m_pal_data,
    output wire          m_dec_valid,
    input  wire          m_dec_ready,
    output wire [63:0]   m_dec_data,
    output wire          irq
);
    localparam K = 64;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_cod_val;
    wire [63:0] n_dato;
    wire [71:0] n_pal;
    wire n_pal_val;
    wire n_dec_val;
    wire [71:0] n_recibida;
    wire [63:0] n_corregido;
    wire [6:0] n_sindrome;
    wire n_err_simple;
    wire n_err_doble;
    wire n_dec_val_sal;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h37A00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_simple;
    reg  c_estado_doble;
    reg  c_estado_desb_pal;
    reg  c_estado_desb_dec;
    wire [6:0] c_sindrome_valor;
    wire rst_nucleo = rst;
    wire [4:0] f_pal_ocupacion;
    wire f_pal_desborde;
    wire [4:0] f_dec_ocupacion;
    wire f_dec_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_simple = n_err_simple;
    wire ps_c_estado_doble = n_err_doble;
    wire ps_c_estado_desb_pal = f_pal_desborde;
    wire ps_c_estado_desb_dec = f_dec_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_simple <= 1'd0;
            c_estado_doble <= 1'd0;
            c_estado_desb_pal <= 1'd0;
            c_estado_desb_dec <= 1'd0;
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
            c_estado_simple <= (c_estado_simple & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_simple;
            c_estado_doble <= (c_estado_doble & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_doble;
            c_estado_desb_pal <= (c_estado_desb_pal & ~((wr_en && wr_idx == 2'd2) ? wm[2] : 1'd0)) | ps_c_estado_desb_pal;
            c_estado_desb_dec <= (c_estado_desb_dec & ~((wr_en && wr_idx == 2'd2) ? wm[3] : 1'd0)) | ps_c_estado_desb_dec;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2, 2'd3: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            2'd2: rd_data = {28'd0, c_estado_desb_dec, c_estado_desb_pal, c_estado_doble, c_estado_simple};   // ESTADO
            2'd3: rd_data = {25'd0, c_sindrome_valor};   // SINDROME
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_sindrome_valor = n_sindrome;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada cod
    assign s_cod_ready = credito_cod;
    assign n_cod_val = s_cod_valid & s_cod_ready;
    assign n_dato = s_cod_data[63:0];
    // ---- flujo de entrada rec
    assign s_rec_ready = credito_rec;
    assign n_dec_val = s_rec_valid & s_rec_ready;
    assign n_recibida = s_rec_data[71:0];
    // ---- flujo de salida pal
    wire [71:0] e_pal = n_pal;
    wire [71:0] d_pal = e_pal;
    wire [71:0] f_pal_din = {d_pal};
    wire [71:0] f_pal_dout;
    wire f_pal_llena, f_pal_vacia;
    assign f_pal_desborde = n_pal_val & f_pal_llena;
    secded_fifo #(.W(72), .AW(4)) fifo_pal (
        .clk(clk), .rst(rst_nucleo), .push(n_pal_val), .din(f_pal_din), .full(f_pal_llena),
        .pop(m_pal_ready), .dout(f_pal_dout), .empty(f_pal_vacia), .count(f_pal_ocupacion));
    assign m_pal_valid = ~f_pal_vacia;
    assign m_pal_data = f_pal_dout[71:0];
    // crédito: cada palabra aceptada en cod saldrá por pal; en camino + en el FIFO < 16
    reg  [5:0] vuelo_pal;
    assign credito_cod = ({1'b0, f_pal_ocupacion} + vuelo_pal) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_pal <= 6'd0;
        else vuelo_pal <= vuelo_pal + (s_cod_valid & s_cod_ready) - n_pal_val;
    // ---- flujo de salida dec
    wire [63:0] e_dec = n_corregido;
    wire [63:0] d_dec = e_dec;
    wire [63:0] f_dec_din = {d_dec};
    wire [63:0] f_dec_dout;
    wire f_dec_llena, f_dec_vacia;
    assign f_dec_desborde = n_dec_val_sal & f_dec_llena;
    secded_fifo #(.W(64), .AW(4)) fifo_dec (
        .clk(clk), .rst(rst_nucleo), .push(n_dec_val_sal), .din(f_dec_din), .full(f_dec_llena),
        .pop(m_dec_ready), .dout(f_dec_dout), .empty(f_dec_vacia), .count(f_dec_ocupacion));
    assign m_dec_valid = ~f_dec_vacia;
    assign m_dec_data = f_dec_dout[63:0];
    // crédito: cada palabra aceptada en rec saldrá por dec; en camino + en el FIFO < 16
    reg  [5:0] vuelo_dec;
    assign credito_rec = ({1'b0, f_dec_ocupacion} + vuelo_dec) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_dec <= 6'd0;
        else vuelo_dec <= vuelo_dec + (s_rec_valid & s_rec_ready) - n_dec_val_sal;
    assign irq = (c_estado_doble & c_ctrl_irq_en) | (c_estado_desb_pal & c_ctrl_irq_en) | (c_estado_desb_dec & c_ctrl_irq_en);

    secded #(.K(K)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .cod_val(n_cod_val),
        .dato(n_dato),
        .pal(n_pal),
        .pal_val(n_pal_val),
        .dec_val(n_dec_val),
        .recibida(n_recibida),
        .corregido(n_corregido),
        .sindrome(n_sindrome),
        .err_simple(n_err_simple),
        .err_doble(n_err_doble),
        .dec_val_sal(n_dec_val_sal)
    );
endmodule
