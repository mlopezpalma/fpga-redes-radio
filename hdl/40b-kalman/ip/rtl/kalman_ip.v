// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 40b-kalman: la IP «Filtro de Kalman de inclinación con sesgo» sin bus: registros, flujos e interrupción alrededor del
// núcleo kalman. Los envoltorios kalman_axi, kalman_avalon y kalman_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module kalman_ip (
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
    input  wire          s_wz_valid,
    output wire          s_wz_ready,
    input  wire [47:0]   s_wz_data,
    output wire          m_est_valid,
    input  wire          m_est_ready,
    output wire [63:0]   m_est_data,
    output wire          m_est_user
);
    localparam Q00 = 43;
    localparam Q11 = 1024;
    localparam R = 9000000;
    localparam P0 = 268435456;
    localparam PB0 = 4194304;
    localparam GAMMA = 16;
    localparam NREJ = 10;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_w;
    wire [31:0] n_z;
    wire n_val_sal;
    wire [31:0] n_theta;
    wire [31:0] n_sesgo;
    wire n_anom;
    wire [23:0] n_k0;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h40B00100;
    wire [23:0] c_k0_valor;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    reg  c_estado_anom;
    wire rst_nucleo = rst;
    wire [4:0] f_est_ocupacion;
    wire f_est_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_est_desborde;
    wire ps_c_estado_anom = n_anom;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_estado_desb <= 1'd0;
            c_estado_anom <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[8] : 1'd0)) | ps_c_estado_desb;
            c_estado_anom <= (c_estado_anom & ~((wr_en && wr_idx == 2'd2) ? wm[9] : 1'd0)) | ps_c_estado_anom;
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
            2'd1: rd_data = {8'd0, c_k0_valor};   // K0
            2'd2: rd_data = {22'd0, c_estado_anom, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_k0_valor = n_k0;
    assign c_estado_ocupacion = f_est_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada wz
    reg [6:0] espera_wz;
    wire libre_wz = (espera_wz == 7'd0);
    always @(posedge clk)
        if (rst_nucleo) espera_wz <= 7'd0;
        else if (s_wz_valid & s_wz_ready) espera_wz <= 7'd91;
        else if (!libre_wz) espera_wz <= espera_wz - 7'd1;
    assign s_wz_ready = credito_wz & libre_wz;
    assign n_val_ent = s_wz_valid & s_wz_ready;
    assign n_w = s_wz_data[15:0];
    assign n_z = s_wz_data[47:16];
    // ---- flujo de salida est
    wire [63:0] e_est = {n_sesgo, n_theta};
    wire [63:0] d_est = e_est;
    wire [64:0] f_est_din = {n_anom, d_est};
    wire [64:0] f_est_dout;
    wire f_est_llena, f_est_vacia;
    assign f_est_desborde = n_val_sal & f_est_llena;
    kalman_fifo #(.W(65), .AW(4)) fifo_est (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_est_din), .full(f_est_llena),
        .pop(m_est_ready), .dout(f_est_dout), .empty(f_est_vacia), .count(f_est_ocupacion));
    assign m_est_valid = ~f_est_vacia;
    assign m_est_data = f_est_dout[63:0];
    assign m_est_user = f_est_dout[64];
    // crédito: cada palabra aceptada en wz saldrá por est; en camino + en el FIFO < 16
    reg  [5:0] vuelo_est;
    assign credito_wz = ({1'b0, f_est_ocupacion} + vuelo_est) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_est <= 6'd0;
        else vuelo_est <= vuelo_est + (s_wz_valid & s_wz_ready) - n_val_sal;

    kalman #(.Q00(Q00), .Q11(Q11), .R(R), .P0(P0), .PB0(PB0), .GAMMA(GAMMA), .NREJ(NREJ)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .w(n_w),
        .z(n_z),
        .val_sal(n_val_sal),
        .theta(n_theta),
        .sesgo(n_sesgo),
        .anom(n_anom),
        .k0(n_k0)
    );
endmodule
