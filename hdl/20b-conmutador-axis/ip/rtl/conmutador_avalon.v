// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 20b-conmutador-axis: «Conmutador AXI4-Stream de 4 a 2» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module conmutador_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [15:0]   asi_x0_data,
    input  wire          asi_x0_valid,
    output wire          asi_x0_ready,
    input  wire          asi_x0_startofpacket,
    input  wire          asi_x0_endofpacket,
    input  wire          asi_x0_channel,
    input  wire [15:0]   asi_x1_data,
    input  wire          asi_x1_valid,
    output wire          asi_x1_ready,
    input  wire          asi_x1_startofpacket,
    input  wire          asi_x1_endofpacket,
    input  wire          asi_x1_channel,
    input  wire [15:0]   asi_x2_data,
    input  wire          asi_x2_valid,
    output wire          asi_x2_ready,
    input  wire          asi_x2_startofpacket,
    input  wire          asi_x2_endofpacket,
    input  wire          asi_x2_channel,
    input  wire [15:0]   asi_x3_data,
    input  wire          asi_x3_valid,
    output wire          asi_x3_ready,
    input  wire          asi_x3_startofpacket,
    input  wire          asi_x3_endofpacket,
    input  wire          asi_x3_channel,
    output wire [15:0]   aso_y0_data,
    output wire          aso_y0_valid,
    input  wire          aso_y0_ready,
    output wire          aso_y0_startofpacket,
    output wire          aso_y0_endofpacket,
    output wire [1:0]    aso_y0_channel,
    output wire [15:0]   aso_y1_data,
    output wire          aso_y1_valid,
    input  wire          aso_y1_ready,
    output wire          aso_y1_startofpacket,
    output wire          aso_y1_endofpacket,
    output wire [1:0]    aso_y1_channel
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
    reg pr_aso_y0_data;
    assign aso_y0_startofpacket = pr_aso_y0_data;
    always @(posedge clk_i)
        if (rst_i) pr_aso_y0_data <= 1'b1;
        else if (aso_y0_valid & aso_y0_ready) pr_aso_y0_data <= aso_y0_endofpacket;
    // la primera palabra tras un último
    reg pr_aso_y1_data;
    assign aso_y1_startofpacket = pr_aso_y1_data;
    always @(posedge clk_i)
        if (rst_i) pr_aso_y1_data <= 1'b1;
        else if (aso_y1_valid & aso_y1_ready) pr_aso_y1_data <= aso_y1_endofpacket;
    conmutador_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_x0_valid(asi_x0_valid), .s_x0_ready(asi_x0_ready), .s_x0_data(asi_x0_data),
        .s_x0_last(asi_x0_endofpacket), .s_x0_user(asi_x0_channel), .s_x1_valid(asi_x1_valid),
        .s_x1_ready(asi_x1_ready), .s_x1_data(asi_x1_data), .s_x1_last(asi_x1_endofpacket),
        .s_x1_user(asi_x1_channel), .s_x2_valid(asi_x2_valid), .s_x2_ready(asi_x2_ready),
        .s_x2_data(asi_x2_data), .s_x2_last(asi_x2_endofpacket), .s_x2_user(asi_x2_channel),
        .s_x3_valid(asi_x3_valid), .s_x3_ready(asi_x3_ready), .s_x3_data(asi_x3_data),
        .s_x3_last(asi_x3_endofpacket), .s_x3_user(asi_x3_channel), .m_y0_valid(aso_y0_valid),
        .m_y0_ready(aso_y0_ready), .m_y0_data(aso_y0_data), .m_y0_last(aso_y0_endofpacket),
        .m_y0_user(aso_y0_channel), .m_y1_valid(aso_y1_valid), .m_y1_ready(aso_y1_ready),
        .m_y1_data(aso_y1_data), .m_y1_last(aso_y1_endofpacket), .m_y1_user(aso_y1_channel)
    );
endmodule
