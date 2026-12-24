// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 36a-8b10b: «Codificador y decodificador 8b/10b» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module c8b10b_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [7:0]    asi_cod_ent_data,
    input  wire          asi_cod_ent_valid,
    output wire          asi_cod_ent_ready,
    input  wire          asi_cod_ent_channel,
    input  wire [15:0]   asi_dec_ent_data,
    input  wire          asi_dec_ent_valid,
    output wire          asi_dec_ent_ready,
    output wire [15:0]   aso_cod_data,
    output wire          aso_cod_valid,
    input  wire          aso_cod_ready,
    output wire          aso_cod_channel,
    output wire [15:0]   aso_dec_data,
    output wire          aso_dec_valid,
    input  wire          aso_dec_ready,
    output wire [1:0]    aso_dec_channel,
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
    c8b10b_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_cod_ent_valid(asi_cod_ent_valid), .s_cod_ent_ready(asi_cod_ent_ready),
        .s_cod_ent_data(asi_cod_ent_data), .s_cod_ent_user(asi_cod_ent_channel),
        .s_dec_ent_valid(asi_dec_ent_valid), .s_dec_ent_ready(asi_dec_ent_ready),
        .s_dec_ent_data(asi_dec_ent_data), .m_cod_valid(aso_cod_valid), .m_cod_ready(aso_cod_ready),
        .m_cod_data(aso_cod_data), .m_cod_user(aso_cod_channel), .m_dec_valid(aso_dec_valid),
        .m_dec_ready(aso_dec_ready), .m_dec_data(aso_dec_data), .m_dec_user(aso_dec_channel),
        .irq(ins_irq_irq)
    );
endmodule
