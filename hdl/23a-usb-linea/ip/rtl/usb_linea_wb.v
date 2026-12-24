// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 23a-usb-linea: «Línea USB de velocidad completa» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module usb_linea_wb (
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
    input  wire [7:0]    sink_tx_data,
    input  wire          sink_tx_valid,
    output wire          sink_tx_ready,
    input  wire          sink_tx_first,
    input  wire          sink_tx_last,
    input  wire          sink_tx_user,
    output wire [7:0]    source_rx_data,
    output wire          source_rx_valid,
    input  wire          source_rx_ready,
    output wire          irq,
    output wire          dp_o,
    output wire          dn_o,
    output wire          oe,
    input  wire          dp_i,
    input  wire          dn_i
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
    usb_linea_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_tx_valid(sink_tx_valid), .s_tx_ready(sink_tx_ready), .s_tx_data(sink_tx_data),
        .s_tx_last(sink_tx_last), .s_tx_user(sink_tx_user), .m_rx_valid(source_rx_valid),
        .m_rx_ready(source_rx_ready), .m_rx_data(source_rx_data), .irq(irq), .dp_o(dp_o),
        .dn_o(dn_o), .oe(oe), .dp_i(dp_i), .dn_i(dn_i)
    );
endmodule
