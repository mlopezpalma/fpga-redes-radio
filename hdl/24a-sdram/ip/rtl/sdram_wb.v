// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 24a-sdram: «Controlador de SDRAM SDR de 32 bits» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module sdram_wb #(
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
    input  wire          rst,   // síncrono, alto
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [1:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output reg  [31:0]   wb_dat_o,
    output reg           wb_ack_o,
    output reg           wb_err_o,
    input  wire [63:0]   sink_pet_data,
    input  wire          sink_pet_valid,
    output wire          sink_pet_ready,
    output wire [31:0]   source_lec_data,
    output wire          source_lec_valid,
    input  wire          source_lec_ready,
    output wire          irq,
    output wire          sd_cs_n,
    output wire          sd_ras_n,
    output wire          sd_cas_n,
    output wire          sd_we_n,
    output wire [1:0]    sd_ba,
    output wire [10:0]   sd_a,
    output wire [3:0]    sd_dqm,
    output wire [31:0]   sd_dq_o,
    output wire          sd_dq_oe,
    input  wire [31:0]   sd_dq_i
);
    wire clk_i = clk;
    wire rst_i = rst;
    wire          wr_en, wr_err, rd_err;
    wire [1:0]    wr_idx, rd_idx;
    wire [31:0]   wr_data, rd_data;
    wire [3:0]    wr_strb;
    wire acceso = wb_cyc_i & wb_stb_i & ~wb_ack_o & ~wb_err_o;
    assign wr_en = acceso & wb_we_i;
    assign wr_idx = wb_adr_i;
    assign wr_data = wb_dat_i;
    assign wr_strb = wb_sel_i;
    assign rd_idx = wb_adr_i;
    always @(posedge clk) begin
        if (rst_i) begin
            wb_ack_o <= 1'b0; wb_err_o <= 1'b0; wb_dat_o <= 32'd0;
        end else begin
            wb_ack_o <= acceso & ~(wb_we_i ? wr_err : rd_err);
            wb_err_o <= acceso & (wb_we_i ? wr_err : rd_err);
            if (acceso & ~wb_we_i) wb_dat_o <= rd_data;
        end
    end
    sdram_ip #(.CL(CL), .TRCD(TRCD), .TRP(TRP), .TRAS(TRAS), .TRC(TRC), .TRRD(TRRD), .TWR(TWR), .TRFC(TRFC), .TMRD(TMRD), .TREFI(TREFI), .TINIT(TINIT), .ABIERTA(ABIERTA)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_pet_valid(sink_pet_valid), .s_pet_ready(sink_pet_ready), .s_pet_data(sink_pet_data),
        .m_lec_valid(source_lec_valid), .m_lec_ready(source_lec_ready), .m_lec_data(source_lec_data),
        .irq(irq), .sd_cs_n(sd_cs_n), .sd_ras_n(sd_ras_n), .sd_cas_n(sd_cas_n), .sd_we_n(sd_we_n),
        .sd_ba(sd_ba), .sd_a(sd_a), .sd_dqm(sd_dqm), .sd_dq_o(sd_dq_o), .sd_dq_oe(sd_dq_oe),
        .sd_dq_i(sd_dq_i)
    );
endmodule
