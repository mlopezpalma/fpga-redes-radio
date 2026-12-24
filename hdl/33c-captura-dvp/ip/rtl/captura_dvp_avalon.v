// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 33c-captura-dvp: «Captura del puerto DVP de una cámara» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module captura_dvp_avalon #(
    parameter Y_IMPAR = 1
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire          pclk,
    input  wire          pclk_reset,
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    output wire [7:0]    aso_y_data,
    output wire          aso_y_valid,
    input  wire          aso_y_ready,
    output wire          aso_y_channel,
    input  wire          coe_vsync,
    input  wire          coe_href,
    input  wire [7:0]    coe_d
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
    captura_dvp_ip #(.Y_IMPAR(Y_IMPAR)) ip (
        .clk(clk_i), .rst(rst_i), .clk_pclk(pclk), .rst_pclk(pclk_reset), .wr_en(wr_en),
        .wr_idx(wr_idx), .wr_data(wr_data), .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx),
        .rd_data(rd_data), .rd_err(rd_err), .m_y_valid(aso_y_valid), .m_y_ready(aso_y_ready),
        .m_y_data(aso_y_data), .m_y_user(aso_y_channel), .vsync(coe_vsync), .href(coe_href),
        .d(coe_d)
    );
endmodule
