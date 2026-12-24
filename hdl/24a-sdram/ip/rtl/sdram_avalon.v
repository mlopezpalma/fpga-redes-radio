// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 24a-sdram: «Controlador de SDRAM SDR de 32 bits» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module sdram_avalon #(
    parameter CL = 2,
    parameter TRCD = 2,
    parameter TRP = 2,
    parameter TRAS = 5,
    parameter TRC = 6,
    parameter TRRD = 2,
    parameter TWR = 2,
    parameter TRFC = 6,
    parameter TMRD = 2,
    parameter TREFI = 1560,
    parameter TINIT = 20000,
    parameter ABIERTA = 1
) (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [63:0]   asi_pet_data,
    input  wire          asi_pet_valid,
    output wire          asi_pet_ready,
    output wire [31:0]   aso_lec_data,
    output wire          aso_lec_valid,
    input  wire          aso_lec_ready,
    output wire          ins_irq_irq,
    output wire          coe_sd_cs_n,
    output wire          coe_sd_ras_n,
    output wire          coe_sd_cas_n,
    output wire          coe_sd_we_n,
    output wire [1:0]    coe_sd_ba,
    output wire [10:0]   coe_sd_a,
    output wire [3:0]    coe_sd_dqm,
    output wire [31:0]   coe_sd_dq_o,
    output wire          coe_sd_dq_oe,
    input  wire [31:0]   coe_sd_dq_i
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
    sdram_ip #(.CL(CL), .TRCD(TRCD), .TRP(TRP), .TRAS(TRAS), .TRC(TRC), .TRRD(TRRD), .TWR(TWR), .TRFC(TRFC), .TMRD(TMRD), .TREFI(TREFI), .TINIT(TINIT), .ABIERTA(ABIERTA)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_pet_valid(asi_pet_valid), .s_pet_ready(asi_pet_ready), .s_pet_data(asi_pet_data),
        .m_lec_valid(aso_lec_valid), .m_lec_ready(aso_lec_ready), .m_lec_data(aso_lec_data),
        .irq(ins_irq_irq), .sd_cs_n(coe_sd_cs_n), .sd_ras_n(coe_sd_ras_n), .sd_cas_n(coe_sd_cas_n),
        .sd_we_n(coe_sd_we_n), .sd_ba(coe_sd_ba), .sd_a(coe_sd_a), .sd_dqm(coe_sd_dqm),
        .sd_dq_o(coe_sd_dq_o), .sd_dq_oe(coe_sd_dq_oe), .sd_dq_i(coe_sd_dq_i)
    );
endmodule
