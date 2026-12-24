// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 34a-uart: «UART 8N1 con sobremuestreo» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module uart_avalon #(
    parameter F_CLK = 100000000,
    parameter BAUD = 115200
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [7:0]    asi_tx_data,
    input  wire          asi_tx_valid,
    output wire          asi_tx_ready,
    output wire [7:0]    aso_rx_data,
    output wire          aso_rx_valid,
    input  wire          aso_rx_ready,
    output wire          ins_irq_irq,
    output wire          coe_txd,
    input  wire          coe_rxd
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
    uart_ip #(.F_CLK(F_CLK), .BAUD(BAUD)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_tx_valid(asi_tx_valid), .s_tx_ready(asi_tx_ready), .s_tx_data(asi_tx_data),
        .m_rx_valid(aso_rx_valid), .m_rx_ready(aso_rx_ready), .m_rx_data(aso_rx_data),
        .irq(ins_irq_irq), .txd(coe_txd), .rxd(coe_rxd)
    );
endmodule
