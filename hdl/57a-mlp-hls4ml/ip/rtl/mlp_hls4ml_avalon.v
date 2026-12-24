// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 57a-mlp-hls4ml: «Red densa 64-16-10 de hls4ml» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module mlp_hls4ml_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [319:0]  asi_x_data,
    input  wire          asi_x_valid,
    output wire          asi_x_ready,
    output wire [215:0]  aso_z_data,
    output wire          aso_z_valid,
    input  wire          aso_z_ready,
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
    mlp_hls4ml_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_x_valid(asi_x_valid), .s_x_ready(asi_x_ready), .s_x_data(asi_x_data),
        .m_z_valid(aso_z_valid), .m_z_ready(aso_z_ready), .m_z_data(aso_z_data), .irq(ins_irq_irq)
    );
endmodule
