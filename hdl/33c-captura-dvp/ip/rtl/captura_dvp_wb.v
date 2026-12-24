// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 33c-captura-dvp: «Captura del puerto DVP de una cámara» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module captura_dvp_wb #(
    parameter Y_IMPAR = 1
) (
    input  wire          clk,
    input  wire          rst,   // síncrono, alto
    input  wire          pclk,
    input  wire          pclk_rst,
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [1:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output reg  [31:0]   wb_dat_o,
    output reg           wb_ack_o,
    output reg           wb_err_o,
    output wire [7:0]    source_y_data,
    output wire          source_y_valid,
    input  wire          source_y_ready,
    output wire          source_y_user,
    input  wire          vsync,
    input  wire          href,
    input  wire [7:0]    d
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
    captura_dvp_ip #(.Y_IMPAR(Y_IMPAR)) ip (
        .clk(clk_i), .rst(rst_i), .clk_pclk(pclk), .rst_pclk(pclk_rst), .wr_en(wr_en),
        .wr_idx(wr_idx), .wr_data(wr_data), .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx),
        .rd_data(rd_data), .rd_err(rd_err), .m_y_valid(source_y_valid), .m_y_ready(source_y_ready),
        .m_y_data(source_y_data), .m_y_user(source_y_user), .vsync(vsync), .href(href), .d(d)
    );
endmodule
