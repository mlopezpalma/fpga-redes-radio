// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 51a-neurona: «Neurona cuantizada de 8 bits» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module neurona_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [47:0]   asi_par_data,
    input  wire          asi_par_valid,
    output wire          asi_par_ready,
    input  wire          asi_par_startofpacket,
    input  wire          asi_par_endofpacket,
    input  wire          asi_par_channel,
    output wire [7:0]    aso_y_data,
    output wire          aso_y_valid,
    input  wire          aso_y_ready,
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
    neurona_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_par_valid(asi_par_valid), .s_par_ready(asi_par_ready), .s_par_data(asi_par_data),
        .s_par_last(asi_par_endofpacket), .s_par_user(asi_par_channel), .m_y_valid(aso_y_valid),
        .m_y_ready(aso_y_ready), .m_y_data(aso_y_data), .irq(ins_irq_irq)
    );
endmodule
