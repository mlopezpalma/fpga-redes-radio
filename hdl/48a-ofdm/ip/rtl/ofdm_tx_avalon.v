// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 48a-ofdm: «Modulador OFDM de 64 subportadoras» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module ofdm_tx_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [7:0]    asi_d_data,
    input  wire          asi_d_valid,
    output wire          asi_d_ready,
    output wire [31:0]   aso_x_data,
    output wire          aso_x_valid,
    input  wire          aso_x_ready,
    output wire          aso_x_channel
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
    ofdm_tx_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_d_valid(asi_d_valid), .s_d_ready(asi_d_ready), .s_d_data(asi_d_data),
        .m_x_valid(aso_x_valid), .m_x_ready(aso_x_ready), .m_x_data(aso_x_data),
        .m_x_user(aso_x_channel)
    );
endmodule
