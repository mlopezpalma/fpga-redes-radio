// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 52a-sistolico: la IP «Array sistólico 4 × 4 de enteros de 8 bits» sin bus: registros, flujos e interrupción alrededor del
// núcleo sistolico. Los envoltorios sistolico_axi, sistolico_avalon y sistolico_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module sistolico_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [2:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [2:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    input  wire          s_ab_valid,
    output wire          s_ab_ready,
    input  wire [63:0]   s_ab_data,
    input  wire          s_ab_last,
    input  wire          s_ab_user,
    output wire          m_c_valid,
    input  wire          m_c_ready,
    output wire [383:0]  m_c_data,
    output wire          irq
);
    localparam N = 4;
    localparam W = 8;
    localparam ACC = 24;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire n_ent_pri;
    wire n_ent_ult;
    wire [31:0] n_a_col;
    wire [31:0] n_b_fila;
    wire n_sal_val;
    wire [383:0] n_c;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h52A00100;
    localparam [7:0] c_forma_n = N;
    localparam [7:0] c_forma_w = W;
    localparam [7:0] c_forma_acc = ACC;
    reg  c_ctrl_irq_en;
    reg  c_estado_c;
    reg  c_estado_desb;
    wire [2:0] c_ocupacion_valor;
    wire rst_nucleo = rst;
    wire [2:0] f_c_ocupacion;
    wire f_c_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_c = n_sal_val;
    wire ps_c_estado_desb = f_c_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_c <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd2: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_c <= (c_estado_c & ~((wr_en && wr_idx == 3'd3) ? wm[0] : 1'd0)) | ps_c_estado_c;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd3) ? wm[1] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {8'd0, c_forma_acc, c_forma_w, c_forma_n};   // FORMA
            3'd2: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            3'd3: rd_data = {30'd0, c_estado_desb, c_estado_c};   // ESTADO
            3'd4: rd_data = {29'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_ocupacion_valor = f_c_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada ab
    assign s_ab_ready = 1'b1;
    assign n_ent_val = s_ab_valid & s_ab_ready;
    assign n_a_col = s_ab_data[31:0];
    assign n_b_fila = s_ab_data[63:32];
    assign n_ent_ult = s_ab_last;
    assign n_ent_pri = s_ab_user;
    // ---- flujo de salida c
    wire [383:0] e_c = n_c;
    wire [383:0] d_c = e_c;
    wire [383:0] f_c_din = {d_c};
    wire [383:0] f_c_dout;
    wire f_c_llena, f_c_vacia;
    assign f_c_desborde = n_sal_val & f_c_llena;
    sistolico_fifo #(.W(384), .AW(2)) fifo_c (
        .clk(clk), .rst(rst_nucleo), .push(n_sal_val), .din(f_c_din), .full(f_c_llena),
        .pop(m_c_ready), .dout(f_c_dout), .empty(f_c_vacia), .count(f_c_ocupacion));
    assign m_c_valid = ~f_c_vacia;
    assign m_c_data = f_c_dout[383:0];
    assign irq = (c_estado_c & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    sistolico #(.N(N), .W(W), .ACC(ACC)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent_pri(n_ent_pri),
        .ent_ult(n_ent_ult),
        .a_col(n_a_col),
        .b_fila(n_b_fila),
        .sal_val(n_sal_val),
        .c(n_c)
    );
endmodule
