// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 37a-hamming: «Codificador y decodificador SECDED (72,64)» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module secded_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [63:0]   asi_cod_data,
    input  wire          asi_cod_valid,
    output wire          asi_cod_ready,
    input  wire [71:0]   asi_rec_data,
    input  wire          asi_rec_valid,
    output wire          asi_rec_ready,
    output wire [71:0]   aso_pal_data,
    output wire          aso_pal_valid,
    input  wire          aso_pal_ready,
    output wire [63:0]   aso_dec_data,
    output wire          aso_dec_valid,
    input  wire          aso_dec_ready,
    output wire          ins_irq_irq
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
    secded_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_cod_valid(asi_cod_valid), .s_cod_ready(asi_cod_ready), .s_cod_data(asi_cod_data),
        .s_rec_valid(asi_rec_valid), .s_rec_ready(asi_rec_ready), .s_rec_data(asi_rec_data),
        .m_pal_valid(aso_pal_valid), .m_pal_ready(aso_pal_ready), .m_pal_data(aso_pal_data),
        .m_dec_valid(aso_dec_valid), .m_dec_ready(aso_dec_ready), .m_dec_data(aso_dec_data),
        .irq(ins_irq_irq)
    );
endmodule
