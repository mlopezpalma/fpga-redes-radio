// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 13b-axis: «Ganancia AXI4-Stream con saturación» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module ganancia_wb #(
    parameter MODO = 2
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
    input  wire [15:0]   sink_x_data,
    input  wire          sink_x_valid,
    output wire          sink_x_ready,
    input  wire          sink_x_first,
    input  wire          sink_x_last,
    output wire [15:0]   source_y_data,
    output wire          source_y_valid,
    input  wire          source_y_ready,
    output wire          source_y_first,
    output wire          source_y_last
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
    reg pr_source_y_data;
    assign source_y_first = pr_source_y_data;
    always @(posedge clk_i)
        if (rst_i) pr_source_y_data <= 1'b1;
        else if (source_y_valid & source_y_ready) pr_source_y_data <= source_y_last;
    ganancia_ip #(.MODO(MODO)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_x_valid(sink_x_valid), .s_x_ready(sink_x_ready), .s_x_data(sink_x_data),
        .s_x_last(sink_x_last), .m_y_valid(source_y_valid), .m_y_ready(source_y_ready),
        .m_y_data(source_y_data), .m_y_last(source_y_last)
    );
endmodule
