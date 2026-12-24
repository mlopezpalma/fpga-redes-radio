// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 60a-cfar: «Detector de ocupación CA-CFAR» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module cfar_avalon #(
    parameter TQ = 87
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [47:0]   asi_esp_data,
    input  wire          asi_esp_valid,
    output wire          asi_esp_ready,
    output wire [7:0]    aso_det_data,
    output wire          aso_det_valid,
    input  wire          aso_det_ready,
    output wire [15:0]   aso_ocu_data,
    output wire          aso_ocu_valid,
    input  wire          aso_ocu_ready,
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
    cfar_ip #(.TQ(TQ)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_esp_valid(asi_esp_valid), .s_esp_ready(asi_esp_ready), .s_esp_data(asi_esp_data),
        .m_det_valid(aso_det_valid), .m_det_ready(aso_det_ready), .m_det_data(aso_det_data),
        .m_ocu_valid(aso_ocu_valid), .m_ocu_ready(aso_ocu_ready), .m_ocu_data(aso_ocu_data),
        .irq(ins_irq_irq)
    );
endmodule
