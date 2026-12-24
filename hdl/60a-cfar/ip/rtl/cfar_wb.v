// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 60a-cfar: «Detector de ocupación CA-CFAR» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module cfar_wb #(
    parameter TQ = 87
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
    input  wire [47:0]   sink_esp_data,
    input  wire          sink_esp_valid,
    output wire          sink_esp_ready,
    output wire [7:0]    source_det_data,
    output wire          source_det_valid,
    input  wire          source_det_ready,
    output wire [15:0]   source_ocu_data,
    output wire          source_ocu_valid,
    input  wire          source_ocu_ready,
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
    cfar_ip #(.TQ(TQ)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_esp_valid(sink_esp_valid), .s_esp_ready(sink_esp_ready), .s_esp_data(sink_esp_data),
        .m_det_valid(source_det_valid), .m_det_ready(source_det_ready), .m_det_data(source_det_data),
        .m_ocu_valid(source_ocu_valid), .m_ocu_ready(source_ocu_ready), .m_ocu_data(source_ocu_data),
        .irq(irq)
    );
endmodule
