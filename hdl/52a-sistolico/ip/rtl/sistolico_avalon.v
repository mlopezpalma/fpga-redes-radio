// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 52a-sistolico: «Array sistólico 4 × 4 de enteros de 8 bits» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module sistolico_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [63:0]   asi_ab_data,
    input  wire          asi_ab_valid,
    output wire          asi_ab_ready,
    input  wire          asi_ab_startofpacket,
    input  wire          asi_ab_endofpacket,
    input  wire          asi_ab_channel,
    output wire [383:0]  aso_c_data,
    output wire          aso_c_valid,
    input  wire          aso_c_ready,
    output wire          ins_irq_irq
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
    sistolico_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_ab_valid(asi_ab_valid), .s_ab_ready(asi_ab_ready), .s_ab_data(asi_ab_data),
        .s_ab_last(asi_ab_endofpacket), .s_ab_user(asi_ab_channel), .m_c_valid(aso_c_valid),
        .m_c_ready(aso_c_ready), .m_c_data(aso_c_data), .irq(ins_irq_irq)
    );
endmodule
