// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 30c-sonometro: «Sonómetro en dBFS» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module sonometro_avalon #(
    parameter K = 12
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [15:0]   asi_x_data,
    input  wire          asi_x_valid,
    output wire          asi_x_ready,
    output wire [15:0]   aso_nivel_data,
    output wire          aso_nivel_valid,
    input  wire          aso_nivel_ready,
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
    sonometro_ip #(.K(K)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_x_valid(asi_x_valid), .s_x_ready(asi_x_ready), .s_x_data(asi_x_data),
        .m_nivel_valid(aso_nivel_valid), .m_nivel_ready(aso_nivel_ready),
        .m_nivel_data(aso_nivel_data), .irq(ins_irq_irq)
    );
endmodule
