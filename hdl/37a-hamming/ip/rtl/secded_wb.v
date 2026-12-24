// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 37a-hamming: «Codificador y decodificador SECDED (72,64)» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module secded_wb (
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
    input  wire [63:0]   sink_cod_data,
    input  wire          sink_cod_valid,
    output wire          sink_cod_ready,
    input  wire [71:0]   sink_rec_data,
    input  wire          sink_rec_valid,
    output wire          sink_rec_ready,
    output wire [71:0]   source_pal_data,
    output wire          source_pal_valid,
    input  wire          source_pal_ready,
    output wire [63:0]   source_dec_data,
    output wire          source_dec_valid,
    input  wire          source_dec_ready,
    output wire          irq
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
    secded_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_cod_valid(sink_cod_valid), .s_cod_ready(sink_cod_ready), .s_cod_data(sink_cod_data),
        .s_rec_valid(sink_rec_valid), .s_rec_ready(sink_rec_ready), .s_rec_data(sink_rec_data),
        .m_pal_valid(source_pal_valid), .m_pal_ready(source_pal_ready), .m_pal_data(source_pal_data),
        .m_dec_valid(source_dec_valid), .m_dec_ready(source_dec_ready), .m_dec_data(source_dec_data),
        .irq(irq)
    );
endmodule
