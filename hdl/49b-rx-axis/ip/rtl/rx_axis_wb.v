// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 49b-rx-axis: «Ruta de recepción del AD9361 al DMA» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module rx_axis_wb #(
    parameter PAQ = 256
) (
    input  wire          clk,
    input  wire          rst,   // síncrono, alto
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [2:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output reg  [31:0]   wb_dat_o,
    output reg           wb_ack_o,
    output reg           wb_err_o,
    output wire [31:0]   source_iq_data,
    output wire          source_iq_valid,
    input  wire          source_iq_ready,
    output wire          source_iq_first,
    output wire          source_iq_last,
    input  wire [5:0]    d_r,
    input  wire [5:0]    d_f,
    input  wire          fr_r,
    input  wire          fr_f
);
    wire clk_i = clk;
    wire rst_i = rst;
    wire          wr_en, wr_err, rd_err;
    wire [2:0]    wr_idx, rd_idx;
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
    reg pr_source_iq_data;
    assign source_iq_first = pr_source_iq_data;
    always @(posedge clk_i)
        if (rst_i) pr_source_iq_data <= 1'b1;
        else if (source_iq_valid & source_iq_ready) pr_source_iq_data <= source_iq_last;
    rx_axis_ip #(.PAQ(PAQ)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .m_iq_valid(source_iq_valid), .m_iq_ready(source_iq_ready), .m_iq_data(source_iq_data),
        .m_iq_last(source_iq_last), .d_r(d_r), .d_f(d_f), .fr_r(fr_r), .fr_f(fr_f)
    );
endmodule
