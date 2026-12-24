// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 46b-demod-qpsk: «Demodulador QPSK con filtro adaptado» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module demod_qpsk_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [31:0]   asi_iq_data,
    input  wire          asi_iq_valid,
    output wire          asi_iq_ready,
    output wire [31:0]   aso_z_data,
    output wire          aso_z_valid,
    input  wire          aso_z_ready,
    output wire [1:0]    aso_z_channel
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
    demod_qpsk_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_iq_valid(asi_iq_valid), .s_iq_ready(asi_iq_ready), .s_iq_data(asi_iq_data),
        .m_z_valid(aso_z_valid), .m_z_ready(aso_z_ready), .m_z_data(aso_z_data),
        .m_z_user(aso_z_channel)
    );
endmodule
