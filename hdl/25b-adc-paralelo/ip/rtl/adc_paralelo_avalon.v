// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 25b-adc-paralelo: «Interfaz de ADC paralelo» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module adc_paralelo_avalon #(
    parameter DIV = 2,
    parameter BINARIO = 1
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    output wire [15:0]   aso_muestra_data,
    output wire          aso_muestra_valid,
    input  wire          aso_muestra_ready,
    output wire [15:0]   aso_suma_data,
    output wire          aso_suma_valid,
    input  wire          aso_suma_ready,
    output wire          ins_irq_irq,
    input  wire [11:0]   coe_d_adc,
    input  wire          coe_otr,
    output wire          coe_adc_clk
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
    adc_paralelo_ip #(.DIV(DIV), .BINARIO(BINARIO)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .m_muestra_valid(aso_muestra_valid), .m_muestra_ready(aso_muestra_ready),
        .m_muestra_data(aso_muestra_data), .m_suma_valid(aso_suma_valid),
        .m_suma_ready(aso_suma_ready), .m_suma_data(aso_suma_data), .irq(ins_irq_irq),
        .d_adc(coe_d_adc), .otr(coe_otr), .adc_clk(coe_adc_clk)
    );
endmodule
