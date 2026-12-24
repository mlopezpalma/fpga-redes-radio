// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 59d-anomalias: «Detector de anomalías de un robot» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module anomalias_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [47:0]   asi_imu_data,
    input  wire          asi_imu_valid,
    output wire          asi_imu_ready,
    output wire [47:0]   aso_res_data,
    output wire          aso_res_valid,
    input  wire          aso_res_ready,
    output wire [31:0]   aso_cls_data,
    output wire          aso_cls_valid,
    input  wire          aso_cls_ready,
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
    anomalias_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_imu_valid(asi_imu_valid), .s_imu_ready(asi_imu_ready), .s_imu_data(asi_imu_data),
        .m_res_valid(aso_res_valid), .m_res_ready(aso_res_ready), .m_res_data(aso_res_data),
        .m_cls_valid(aso_cls_valid), .m_cls_ready(aso_cls_ready), .m_cls_data(aso_cls_data),
        .irq(ins_irq_irq)
    );
endmodule
