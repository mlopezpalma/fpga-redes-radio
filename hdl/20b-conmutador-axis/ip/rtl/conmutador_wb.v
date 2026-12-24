// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 20b-conmutador-axis: «Conmutador AXI4-Stream de 4 a 2» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module conmutador_wb (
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
    input  wire [15:0]   sink_x0_data,
    input  wire          sink_x0_valid,
    output wire          sink_x0_ready,
    input  wire          sink_x0_first,
    input  wire          sink_x0_last,
    input  wire          sink_x0_user,
    input  wire [15:0]   sink_x1_data,
    input  wire          sink_x1_valid,
    output wire          sink_x1_ready,
    input  wire          sink_x1_first,
    input  wire          sink_x1_last,
    input  wire          sink_x1_user,
    input  wire [15:0]   sink_x2_data,
    input  wire          sink_x2_valid,
    output wire          sink_x2_ready,
    input  wire          sink_x2_first,
    input  wire          sink_x2_last,
    input  wire          sink_x2_user,
    input  wire [15:0]   sink_x3_data,
    input  wire          sink_x3_valid,
    output wire          sink_x3_ready,
    input  wire          sink_x3_first,
    input  wire          sink_x3_last,
    input  wire          sink_x3_user,
    output wire [15:0]   source_y0_data,
    output wire          source_y0_valid,
    input  wire          source_y0_ready,
    output wire          source_y0_first,
    output wire          source_y0_last,
    output wire [1:0]    source_y0_user,
    output wire [15:0]   source_y1_data,
    output wire          source_y1_valid,
    input  wire          source_y1_ready,
    output wire          source_y1_first,
    output wire          source_y1_last,
    output wire [1:0]    source_y1_user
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
    reg pr_source_y0_data;
    assign source_y0_first = pr_source_y0_data;
    always @(posedge clk_i)
        if (rst_i) pr_source_y0_data <= 1'b1;
        else if (source_y0_valid & source_y0_ready) pr_source_y0_data <= source_y0_last;
    // la primera palabra tras un último
    reg pr_source_y1_data;
    assign source_y1_first = pr_source_y1_data;
    always @(posedge clk_i)
        if (rst_i) pr_source_y1_data <= 1'b1;
        else if (source_y1_valid & source_y1_ready) pr_source_y1_data <= source_y1_last;
    conmutador_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_x0_valid(sink_x0_valid), .s_x0_ready(sink_x0_ready), .s_x0_data(sink_x0_data),
        .s_x0_last(sink_x0_last), .s_x0_user(sink_x0_user), .s_x1_valid(sink_x1_valid),
        .s_x1_ready(sink_x1_ready), .s_x1_data(sink_x1_data), .s_x1_last(sink_x1_last),
        .s_x1_user(sink_x1_user), .s_x2_valid(sink_x2_valid), .s_x2_ready(sink_x2_ready),
        .s_x2_data(sink_x2_data), .s_x2_last(sink_x2_last), .s_x2_user(sink_x2_user),
        .s_x3_valid(sink_x3_valid), .s_x3_ready(sink_x3_ready), .s_x3_data(sink_x3_data),
        .s_x3_last(sink_x3_last), .s_x3_user(sink_x3_user), .m_y0_valid(source_y0_valid),
        .m_y0_ready(source_y0_ready), .m_y0_data(source_y0_data), .m_y0_last(source_y0_last),
        .m_y0_user(source_y0_user), .m_y1_valid(source_y1_valid), .m_y1_ready(source_y1_ready),
        .m_y1_data(source_y1_data), .m_y1_last(source_y1_last), .m_y1_user(source_y1_user)
    );
endmodule
