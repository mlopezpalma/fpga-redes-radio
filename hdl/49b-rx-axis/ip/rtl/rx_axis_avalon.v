// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 49b-rx-axis: «Ruta de recepción del AD9361 al DMA» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module rx_axis_avalon #(
    parameter PAQ = 256
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    output wire [31:0]   aso_iq_data,
    output wire          aso_iq_valid,
    input  wire          aso_iq_ready,
    output wire          aso_iq_startofpacket,
    output wire          aso_iq_endofpacket,
    input  wire [5:0]    coe_d_r,
    input  wire [5:0]    coe_d_f,
    input  wire          coe_fr_r,
    input  wire          coe_fr_f
);
    wire clk_i = clk;
    wire rst_i = reset;
    wire          wr_en, wr_err, rd_err;
    wire [2:0]    wr_idx, rd_idx;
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
    // la primera palabra tras un último
    reg pr_aso_iq_data;
    assign aso_iq_startofpacket = pr_aso_iq_data;
    always @(posedge clk_i)
        if (rst_i) pr_aso_iq_data <= 1'b1;
        else if (aso_iq_valid & aso_iq_ready) pr_aso_iq_data <= aso_iq_endofpacket;
    rx_axis_ip #(.PAQ(PAQ)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .m_iq_valid(aso_iq_valid), .m_iq_ready(aso_iq_ready), .m_iq_data(aso_iq_data),
        .m_iq_last(aso_iq_endofpacket), .d_r(coe_d_r), .d_f(coe_d_f), .fr_r(coe_fr_r),
        .fr_f(coe_fr_f)
    );
endmodule
