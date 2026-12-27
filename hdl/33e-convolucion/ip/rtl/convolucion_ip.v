// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 33e-convolucion: la IP «Convolución 3 × 3 programable» sin bus: registros, flujos e interrupción alrededor del
// núcleo convolucion. Los envoltorios convolucion_axi, convolucion_avalon y convolucion_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module convolucion_ip (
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [7:0]    s_x_data,
    input  wire          s_x_user,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [7:0]    m_y_data,
    output wire          m_y_user
);
    localparam ANCHO = 640;
    localparam BPP = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_e;
    wire n_sof_e;
    wire [7:0] n_pix_e;
    wire [7:0] n_k0;
    wire [7:0] n_k1;
    wire [7:0] n_k2;
    wire [7:0] n_k3;
    wire [7:0] n_k4;
    wire [7:0] n_k5;
    wire [7:0] n_k6;
    wire [7:0] n_k7;
    wire [7:0] n_k8;
    wire [3:0] n_desp;
    wire [7:0] n_sesgo;
    wire n_val_s;
    wire n_sof_s;
    wire [7:0] n_pix_s;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h33E00100;
    localparam [11:0] c_ancho_valor = ANCHO;
    reg  [7:0] c_fila0_k0;
    reg  [7:0] c_fila0_k1;
    reg  [7:0] c_fila0_k2;
    reg  [7:0] c_fila1_k3;
    reg  [7:0] c_fila1_k4;
    reg  [7:0] c_fila1_k5;
    reg  [7:0] c_fila2_k6;
    reg  [7:0] c_fila2_k7;
    reg  [7:0] c_fila2_k8;
    reg  [3:0] c_escala_desp;
    reg  [7:0] c_escala_sesgo;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_fila0_k0 <= 8'd0;
            c_fila0_k1 <= 8'd0;
            c_fila0_k2 <= 8'd0;
            c_fila1_k3 <= 8'd0;
            c_fila1_k4 <= 8'd1;
            c_fila1_k5 <= 8'd0;
            c_fila2_k6 <= 8'd0;
            c_fila2_k7 <= 8'd0;
            c_fila2_k8 <= 8'd0;
            c_escala_desp <= 4'd0;
            c_escala_sesgo <= 8'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd2: begin   // FILA0
                        c_fila0_k0 <= (c_fila0_k0 & ~m[7:0]) | wm[7:0];
                        c_fila0_k1 <= (c_fila0_k1 & ~m[15:8]) | wm[15:8];
                        c_fila0_k2 <= (c_fila0_k2 & ~m[23:16]) | wm[23:16];
                    end
                    3'd3: begin   // FILA1
                        c_fila1_k3 <= (c_fila1_k3 & ~m[7:0]) | wm[7:0];
                        c_fila1_k4 <= (c_fila1_k4 & ~m[15:8]) | wm[15:8];
                        c_fila1_k5 <= (c_fila1_k5 & ~m[23:16]) | wm[23:16];
                    end
                    3'd4: begin   // FILA2
                        c_fila2_k6 <= (c_fila2_k6 & ~m[7:0]) | wm[7:0];
                        c_fila2_k7 <= (c_fila2_k7 & ~m[15:8]) | wm[15:8];
                        c_fila2_k8 <= (c_fila2_k8 & ~m[23:16]) | wm[23:16];
                    end
                    3'd5: begin   // ESCALA
                        c_escala_desp <= (c_escala_desp & ~m[3:0]) | wm[3:0];
                        c_escala_sesgo <= (c_escala_sesgo & ~m[15:8]) | wm[15:8];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5, 3'd6: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {20'd0, c_ancho_valor};   // ANCHO
            3'd2: rd_data = {8'd0, c_fila0_k2, c_fila0_k1, c_fila0_k0};   // FILA0
            3'd3: rd_data = {8'd0, c_fila1_k5, c_fila1_k4, c_fila1_k3};   // FILA1
            3'd4: rd_data = {8'd0, c_fila2_k8, c_fila2_k7, c_fila2_k6};   // FILA2
            3'd5: rd_data = {16'd0, c_escala_sesgo, 4'd0, c_escala_desp};   // ESCALA
            3'd6: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_k0 = c_fila0_k0;
    assign n_k1 = c_fila0_k1;
    assign n_k2 = c_fila0_k2;
    assign n_k3 = c_fila1_k3;
    assign n_k4 = c_fila1_k4;
    assign n_k5 = c_fila1_k5;
    assign n_k6 = c_fila2_k6;
    assign n_k7 = c_fila2_k7;
    assign n_k8 = c_fila2_k8;
    assign n_desp = c_escala_desp;
    assign n_sesgo = c_escala_sesgo;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_val_e = s_x_valid & s_x_ready;
    assign n_pix_e = s_x_data[7:0];
    assign n_sof_e = s_x_user;
    // ---- flujo de salida y
    wire [7:0] e_y = n_pix_s;
    wire [7:0] d_y = e_y;
    wire [8:0] f_y_din = {n_sof_s, d_y};
    wire [8:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_s & f_y_llena;
    convolucion_fifo #(.W(9), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_s), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[7:0];
    assign m_y_user = f_y_dout[8];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_val_s;

    convolucion #(.ANCHO(ANCHO), .BPP(BPP)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_e(n_val_e),
        .sof_e(n_sof_e),
        .pix_e(n_pix_e),
        .k0(n_k0),
        .k1(n_k1),
        .k2(n_k2),
        .k3(n_k3),
        .k4(n_k4),
        .k5(n_k5),
        .k6(n_k6),
        .k7(n_k7),
        .k8(n_k8),
        .desp(n_desp),
        .sesgo(n_sesgo),
        .val_s(n_val_s),
        .sof_s(n_sof_s),
        .pix_s(n_pix_s)
    );
endmodule
