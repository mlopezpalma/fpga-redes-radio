// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 41a-estereo-sad: «Estéreo por SAD de 3 × 3 y 16 disparidades» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module estereo_sad_wb (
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
    input  wire [15:0]   sink_par_data,
    input  wire          sink_par_valid,
    output wire          sink_par_ready,
    input  wire          sink_par_user,
    output wire [15:0]   source_disp_data,
    output wire          source_disp_valid,
    input  wire          source_disp_ready,
    output wire          source_disp_first,
    output wire          source_disp_last,
    output wire [1:0]    source_disp_user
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
    // la primera palabra tras un último
    reg pr_source_disp_data;
    assign source_disp_first = pr_source_disp_data;
    always @(posedge clk_i)
        if (rst_i) pr_source_disp_data <= 1'b1;
        else if (source_disp_valid & source_disp_ready) pr_source_disp_data <= source_disp_last;
    estereo_sad_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_par_valid(sink_par_valid), .s_par_ready(sink_par_ready), .s_par_data(sink_par_data),
        .s_par_user(sink_par_user), .m_disp_valid(source_disp_valid),
        .m_disp_ready(source_disp_ready), .m_disp_data(source_disp_data),
        .m_disp_last(source_disp_last), .m_disp_user(source_disp_user)
    );
endmodule
