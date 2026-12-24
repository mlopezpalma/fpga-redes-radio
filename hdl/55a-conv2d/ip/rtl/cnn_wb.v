// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 55a-conv2d: «Extractor convolucional de MNIST» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module cnn_wb (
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
    input  wire [7:0]    sink_pix_data,
    input  wire          sink_pix_valid,
    output wire          sink_pix_ready,
    input  wire          sink_pix_user,
    output wire [63:0]   source_car_data,
    output wire          source_car_valid,
    input  wire          source_car_ready,
    output wire          source_car_first,
    output wire          source_car_last,
    output wire          source_car_user,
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
    // la primera palabra tras un último
    reg pr_source_car_data;
    assign source_car_first = pr_source_car_data;
    always @(posedge clk_i)
        if (rst_i) pr_source_car_data <= 1'b1;
        else if (source_car_valid & source_car_ready) pr_source_car_data <= source_car_last;
    cnn_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_pix_valid(sink_pix_valid), .s_pix_ready(sink_pix_ready), .s_pix_data(sink_pix_data),
        .s_pix_user(sink_pix_user), .m_car_valid(source_car_valid), .m_car_ready(source_car_ready),
        .m_car_data(source_car_data), .m_car_last(source_car_last), .m_car_user(source_car_user),
        .irq(irq)
    );
endmodule
