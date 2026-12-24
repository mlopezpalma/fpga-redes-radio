// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 20a-esclavo-axi: «Memoria AXI4 de 256 palabras» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// El núcleo tiene bus axi4: puente en mem_axi4_puente.v.
module mem_axi4_wb (
    input  wire          clk,
    input  wire          rst,   // síncrono, alto
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [7:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output wire [31:0]   wb_dat_o,
    output wire          wb_ack_o,
    output wire          wb_err_o
);
    wire clk_i = clk;
    wire rst_i = rst;
    wire [3:0]    nb_awid;
    wire [9:0]    nb_awaddr;
    wire [7:0]    nb_awlen;
    wire [2:0]    nb_awsize;
    wire [1:0]    nb_awburst;
    wire          nb_awvalid;
    wire          nb_awready;
    wire [31:0]   nb_wdata;
    wire [3:0]    nb_wstrb;
    wire          nb_wlast;
    wire          nb_wvalid;
    wire          nb_wready;
    wire [3:0]    nb_bid;
    wire [1:0]    nb_bresp;
    wire          nb_bvalid;
    wire          nb_bready;
    wire [3:0]    nb_arid;
    wire [9:0]    nb_araddr;
    wire [7:0]    nb_arlen;
    wire [2:0]    nb_arsize;
    wire [1:0]    nb_arburst;
    wire          nb_arvalid;
    wire          nb_arready;
    wire [3:0]    nb_rid;
    wire [31:0]   nb_rdata;
    wire [1:0]    nb_rresp;
    wire          nb_rlast;
    wire          nb_rvalid;
    wire          nb_rready;
    // puente: el bus del envoltorio → petición → el bus nativo del núcleo
    wire q_val, q_listo, q_esc, r_val, r_err;
    wire [7:0]    q_adr;
    wire [31:0] q_dat, r_dat;
    wire [3:0] q_sel;
    mem_axi4_desde_wb desde (.clk(clk_i), .rst(rst_i), .wb_cyc_i(wb_cyc_i), .wb_stb_i(wb_stb_i), .wb_we_i(wb_we_i), .wb_adr_i(wb_adr_i), .wb_sel_i(wb_sel_i), .wb_dat_i(wb_dat_i), .wb_dat_o(wb_dat_o), .wb_ack_o(wb_ack_o), .wb_err_o(wb_err_o),
        .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err));
    mem_axi4_hacia_axi hacia (.clk(clk_i), .rst(rst_i), .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err),
        .m_awaddr(nb_awaddr), .m_awvalid(nb_awvalid), .m_awready(nb_awready), .m_wdata(nb_wdata), .m_wstrb(nb_wstrb), .m_wvalid(nb_wvalid), .m_wready(nb_wready), .m_bresp(nb_bresp), .m_bvalid(nb_bvalid), .m_bready(nb_bready), .m_araddr(nb_araddr), .m_arvalid(nb_arvalid), .m_arready(nb_arready), .m_rdata(nb_rdata), .m_rresp(nb_rresp), .m_rvalid(nb_rvalid), .m_rready(nb_rready));
    assign nb_awid = 0;
    assign nb_arid = 0;
    assign nb_awlen = 8'd0;
    assign nb_arlen = 8'd0;
    assign nb_awsize = 3'd2;
    assign nb_arsize = 3'd2;
    assign nb_awburst = 2'd1;
    assign nb_arburst = 2'd1;
    assign nb_wlast = 1'b1;
    mem_axi4_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_awid(nb_awid), .nb_awaddr(nb_awaddr), .nb_awlen(nb_awlen),
        .nb_awsize(nb_awsize), .nb_awburst(nb_awburst), .nb_awvalid(nb_awvalid),
        .nb_awready(nb_awready), .nb_wdata(nb_wdata), .nb_wstrb(nb_wstrb), .nb_wlast(nb_wlast),
        .nb_wvalid(nb_wvalid), .nb_wready(nb_wready), .nb_bid(nb_bid), .nb_bresp(nb_bresp),
        .nb_bvalid(nb_bvalid), .nb_bready(nb_bready), .nb_arid(nb_arid), .nb_araddr(nb_araddr),
        .nb_arlen(nb_arlen), .nb_arsize(nb_arsize), .nb_arburst(nb_arburst), .nb_arvalid(nb_arvalid),
        .nb_arready(nb_arready), .nb_rid(nb_rid), .nb_rdata(nb_rdata), .nb_rresp(nb_rresp),
        .nb_rlast(nb_rlast), .nb_rvalid(nb_rvalid), .nb_rready(nb_rready)
    );
endmodule
