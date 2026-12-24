// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 40b-kalman: «Filtro de Kalman de inclinación con sesgo» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module kalman_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [47:0]   asi_wz_data,
    input  wire          asi_wz_valid,
    output wire          asi_wz_ready,
    output wire [63:0]   aso_est_data,
    output wire          aso_est_valid,
    input  wire          aso_est_ready,
    output wire          aso_est_channel
);
    wire clk_i = clk;
    wire rst_i = reset;
    wire          wr_en, wr_err, rd_err;
    wire [1:0]    wr_idx, rd_idx;
    wire [31:0]   wr_data, rd_data;
    wire [3:0]    wr_strb;
    assign wr_en = avs_write;
    assign wr_idx = avs_address;
    assign wr_data = avs_writedata;
    assign wr_strb = avs_byteenable;
    assign rd_idx = avs_address;
    // fuera del mapa: se lee 0 y la escritura no hace nada (sin señal response)
    always @(posedge clk)
        if (avs_read) avs_readdata <= rd_data;
    kalman_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_wz_valid(asi_wz_valid), .s_wz_ready(asi_wz_ready), .s_wz_data(asi_wz_data),
        .m_est_valid(aso_est_valid), .m_est_ready(aso_est_ready), .m_est_data(aso_est_data),
        .m_est_user(aso_est_channel)
    );
endmodule
