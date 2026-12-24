// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 41a-estereo-sad: «Estéreo por SAD de 3 × 3 y 16 disparidades» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module estereo_sad_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [15:0]   asi_par_data,
    input  wire          asi_par_valid,
    output wire          asi_par_ready,
    input  wire          asi_par_channel,
    output wire [15:0]   aso_disp_data,
    output wire          aso_disp_valid,
    input  wire          aso_disp_ready,
    output wire          aso_disp_startofpacket,
    output wire          aso_disp_endofpacket,
    output wire [1:0]    aso_disp_channel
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
    reg pr_aso_disp_data;
    assign aso_disp_startofpacket = pr_aso_disp_data;
    always @(posedge clk_i)
        if (rst_i) pr_aso_disp_data <= 1'b1;
        else if (aso_disp_valid & aso_disp_ready) pr_aso_disp_data <= aso_disp_endofpacket;
    estereo_sad_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_par_valid(asi_par_valid), .s_par_ready(asi_par_ready), .s_par_data(asi_par_data),
        .s_par_user(asi_par_channel), .m_disp_valid(aso_disp_valid), .m_disp_ready(aso_disp_ready),
        .m_disp_data(aso_disp_data), .m_disp_last(aso_disp_endofpacket),
        .m_disp_user(aso_disp_channel)
    );
endmodule
