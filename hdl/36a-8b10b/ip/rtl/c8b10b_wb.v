// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 36a-8b10b: «Codificador y decodificador 8b/10b» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module c8b10b_wb (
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
    input  wire [7:0]    sink_cod_ent_data,
    input  wire          sink_cod_ent_valid,
    output wire          sink_cod_ent_ready,
    input  wire          sink_cod_ent_user,
    input  wire [15:0]   sink_dec_ent_data,
    input  wire          sink_dec_ent_valid,
    output wire          sink_dec_ent_ready,
    output wire [15:0]   source_cod_data,
    output wire          source_cod_valid,
    input  wire          source_cod_ready,
    output wire          source_cod_user,
    output wire [15:0]   source_dec_data,
    output wire          source_dec_valid,
    input  wire          source_dec_ready,
    output wire [1:0]    source_dec_user,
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
    c8b10b_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_cod_ent_valid(sink_cod_ent_valid), .s_cod_ent_ready(sink_cod_ent_ready),
        .s_cod_ent_data(sink_cod_ent_data), .s_cod_ent_user(sink_cod_ent_user),
        .s_dec_ent_valid(sink_dec_ent_valid), .s_dec_ent_ready(sink_dec_ent_ready),
        .s_dec_ent_data(sink_dec_ent_data), .m_cod_valid(source_cod_valid),
        .m_cod_ready(source_cod_ready), .m_cod_data(source_cod_data), .m_cod_user(source_cod_user),
        .m_dec_valid(source_dec_valid), .m_dec_ready(source_dec_ready), .m_dec_data(source_dec_data),
        .m_dec_user(source_dec_user), .irq(irq)
    );
endmodule
