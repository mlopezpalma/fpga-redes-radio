// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 59d-anomalias: «Detector de anomalías de un robot» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module anomalias_wb (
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
    input  wire [47:0]   sink_imu_data,
    input  wire          sink_imu_valid,
    output wire          sink_imu_ready,
    output wire [47:0]   source_res_data,
    output wire          source_res_valid,
    input  wire          source_res_ready,
    output wire [31:0]   source_cls_data,
    output wire          source_cls_valid,
    input  wire          source_cls_ready,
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
    anomalias_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_imu_valid(sink_imu_valid), .s_imu_ready(sink_imu_ready), .s_imu_data(sink_imu_data),
        .m_res_valid(source_res_valid), .m_res_ready(source_res_ready), .m_res_data(source_res_data),
        .m_cls_valid(source_cls_valid), .m_cls_ready(source_cls_ready), .m_cls_data(source_cls_data),
        .irq(irq)
    );
endmodule
