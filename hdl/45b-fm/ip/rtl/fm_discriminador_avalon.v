// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 45b-fm: «Discriminador de FM por arcotangente» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module fm_discriminador_avalon (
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
    output wire [31:0]   aso_a_data,
    output wire          aso_a_valid,
    input  wire          aso_a_ready,
    output wire [17:0]   aso_a_channel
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
    fm_discriminador_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_iq_valid(asi_iq_valid), .s_iq_ready(asi_iq_ready), .s_iq_data(asi_iq_data),
        .m_a_valid(aso_a_valid), .m_a_ready(aso_a_ready), .m_a_data(aso_a_data),
        .m_a_user(aso_a_channel)
    );
endmodule
