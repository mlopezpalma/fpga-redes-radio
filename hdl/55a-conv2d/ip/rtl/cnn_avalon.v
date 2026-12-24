// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 55a-conv2d: «Extractor convolucional de MNIST» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module cnn_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [7:0]    asi_pix_data,
    input  wire          asi_pix_valid,
    output wire          asi_pix_ready,
    input  wire          asi_pix_channel,
    output wire [63:0]   aso_car_data,
    output wire          aso_car_valid,
    input  wire          aso_car_ready,
    output wire          aso_car_startofpacket,
    output wire          aso_car_endofpacket,
    output wire          aso_car_channel,
    output wire          ins_irq_irq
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
    // la primera palabra tras un último
    reg pr_aso_car_data;
    assign aso_car_startofpacket = pr_aso_car_data;
    always @(posedge clk_i)
        if (rst_i) pr_aso_car_data <= 1'b1;
        else if (aso_car_valid & aso_car_ready) pr_aso_car_data <= aso_car_endofpacket;
    cnn_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_pix_valid(asi_pix_valid), .s_pix_ready(asi_pix_ready), .s_pix_data(asi_pix_data),
        .s_pix_user(asi_pix_channel), .m_car_valid(aso_car_valid), .m_car_ready(aso_car_ready),
        .m_car_data(aso_car_data), .m_car_last(aso_car_endofpacket), .m_car_user(aso_car_channel),
        .irq(ins_irq_irq)
    );
endmodule
