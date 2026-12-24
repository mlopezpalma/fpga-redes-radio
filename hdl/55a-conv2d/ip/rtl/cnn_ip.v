// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 55a-conv2d: la IP «Extractor convolucional de MNIST» sin bus: registros, flujos e interrupción alrededor del
// núcleo cnn. Los envoltorios cnn_axi, cnn_avalon y cnn_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module cnn_ip (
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
    input  wire          s_pix_valid,
    output wire          s_pix_ready,
    input  wire [7:0]    s_pix_data,
    input  wire          s_pix_user,
    output wire          m_car_valid,
    input  wire          m_car_ready,
    output wire [63:0]   m_car_data,
    output wire          m_car_last,
    output wire          m_car_user,
    output wire          irq
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_e;
    wire n_sof_e;
    wire [7:0] n_pix_e;
    wire n_c1_val;
    wire n_p1_val;
    wire n_c2_val;
    wire n_val_s;
    wire n_sof_s;
    wire [31:0] n_c1_pix;
    wire [31:0] n_p1_pix;
    wire [63:0] n_c2_pix;
    wire [63:0] n_pix_s;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h55A00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_car;
    reg  c_estado_desb;
    wire [5:0] c_ocupacion_valor;
    wire rst_nucleo = rst;
    wire [5:0] f_car_ocupacion;
    wire f_car_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_car = n_val_s;
    wire ps_c_estado_desb = f_car_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_car <= 1'd0;
            c_estado_desb <= 1'd0;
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
            c_estado_car <= (c_estado_car & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_car;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            2'd2: rd_data = {30'd0, c_estado_desb, c_estado_car};   // ESTADO
            2'd3: rd_data = {26'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_ocupacion_valor = f_car_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada pix
    reg [3:0] espera_pix;
    wire libre_pix = (espera_pix == 4'd0);
    always @(posedge clk)
        if (rst_nucleo) espera_pix <= 4'd0;
        else if (s_pix_valid & s_pix_ready) espera_pix <= 4'd15;
        else if (!libre_pix) espera_pix <= espera_pix - 4'd1;
    assign s_pix_ready = libre_pix;
    assign n_val_e = s_pix_valid & s_pix_ready;
    assign n_pix_e = s_pix_data[7:0];
    assign n_sof_e = s_pix_user;
    // ---- flujo de salida car
    wire [63:0] e_car = n_pix_s;
    wire [63:0] d_car = e_car;
    // tlast cada 25 palabras, contadas desde el reset
    reg [31:0] cuenta_car;
    wire ult_car = (cuenta_car == (25) - 1);
    always @(posedge clk)
        if (rst_nucleo) cuenta_car <= 32'd0;
        else if (n_val_s) cuenta_car <= ult_car ? 32'd0 : cuenta_car + 32'd1;
    wire [65:0] f_car_din = {ult_car, n_sof_s, d_car};
    wire [65:0] f_car_dout;
    wire f_car_llena, f_car_vacia;
    assign f_car_desborde = n_val_s & f_car_llena;
    cnn_fifo #(.W(66), .AW(5)) fifo_car (
        .clk(clk), .rst(rst_nucleo), .push(n_val_s), .din(f_car_din), .full(f_car_llena),
        .pop(m_car_ready), .dout(f_car_dout), .empty(f_car_vacia), .count(f_car_ocupacion));
    assign m_car_valid = ~f_car_vacia;
    assign m_car_data = f_car_dout[63:0];
    assign m_car_user = f_car_dout[64];
    assign m_car_last = f_car_dout[65];
    assign irq = (c_estado_car & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    cnn nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_e(n_val_e),
        .sof_e(n_sof_e),
        .pix_e(n_pix_e),
        .c1_val(n_c1_val),
        .p1_val(n_p1_val),
        .c2_val(n_c2_val),
        .val_s(n_val_s),
        .sof_s(n_sof_s),
        .c1_pix(n_c1_pix),
        .p1_pix(n_p1_pix),
        .c2_pix(n_c2_pix),
        .pix_s(n_pix_s)
    );
endmodule
