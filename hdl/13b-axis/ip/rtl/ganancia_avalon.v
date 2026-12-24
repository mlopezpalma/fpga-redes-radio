// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 13b-axis: «Ganancia AXI4-Stream con saturación» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module ganancia_avalon #(
    parameter MODO = 2
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [15:0]   asi_x_data,
    input  wire          asi_x_valid,
    output wire          asi_x_ready,
    input  wire          asi_x_startofpacket,
    input  wire          asi_x_endofpacket,
    output wire [15:0]   aso_y_data,
    output wire          aso_y_valid,
    input  wire          aso_y_ready,
    output wire          aso_y_startofpacket,
    output wire          aso_y_endofpacket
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
    reg pr_aso_y_data;
    assign aso_y_startofpacket = pr_aso_y_data;
    always @(posedge clk_i)
        if (rst_i) pr_aso_y_data <= 1'b1;
        else if (aso_y_valid & aso_y_ready) pr_aso_y_data <= aso_y_endofpacket;
    ganancia_ip #(.MODO(MODO)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_x_valid(asi_x_valid), .s_x_ready(asi_x_ready), .s_x_data(asi_x_data),
        .s_x_last(asi_x_endofpacket), .m_y_valid(aso_y_valid), .m_y_ready(aso_y_ready),
        .m_y_data(aso_y_data), .m_y_last(aso_y_endofpacket)
    );
endmodule
