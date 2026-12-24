// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 20a-esclavo-axi: la IP «Memoria AXI4 de 256 palabras» sin bus: el bus nativo del núcleo (nb_*), flujos e interrupción alrededor del
// núcleo axi_mem. Los envoltorios mem_axi4_axi, mem_axi4_avalon y mem_axi4_wb le ponen el bus.
// El bus nativo (axi4) sale tal cual; los envoltorios de otro bus le ponen un puente.
module mem_axi4_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire [3:0]    nb_awid,
    input  wire [9:0]    nb_awaddr,
    input  wire [7:0]    nb_awlen,
    input  wire [2:0]    nb_awsize,
    input  wire [1:0]    nb_awburst,
    input  wire          nb_awvalid,
    output wire          nb_awready,
    input  wire [31:0]   nb_wdata,
    input  wire [3:0]    nb_wstrb,
    input  wire          nb_wlast,
    input  wire          nb_wvalid,
    output wire          nb_wready,
    output wire [3:0]    nb_bid,
    output wire [1:0]    nb_bresp,
    output wire          nb_bvalid,
    input  wire          nb_bready,
    input  wire [3:0]    nb_arid,
    input  wire [9:0]    nb_araddr,
    input  wire [7:0]    nb_arlen,
    input  wire [2:0]    nb_arsize,
    input  wire [1:0]    nb_arburst,
    input  wire          nb_arvalid,
    output wire          nb_arready,
    output wire [3:0]    nb_rid,
    output wire [31:0]   nb_rdata,
    output wire [1:0]    nb_rresp,
    output wire          nb_rlast,
    output wire          nb_rvalid,
    input  wire          nb_rready
);
    localparam DW = 32;
    localparam AW = 10;
    localparam IDW = 4;
    localparam PAL = 256;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [3:0] n_awid;
    wire [9:0] n_awaddr;
    wire [7:0] n_awlen;
    wire [2:0] n_awsize;
    wire [1:0] n_awburst;
    wire n_awvalid;
    wire n_awready;
    wire [31:0] n_wdata;
    wire [3:0] n_wstrb;
    wire n_wlast;
    wire n_wvalid;
    wire n_wready;
    wire [3:0] n_bid;
    wire [1:0] n_bresp;
    wire n_bvalid;
    wire n_bready;
    wire [3:0] n_arid;
    wire [9:0] n_araddr;
    wire [7:0] n_arlen;
    wire [2:0] n_arsize;
    wire [1:0] n_arburst;
    wire n_arvalid;
    wire n_arready;
    wire [3:0] n_rid;
    wire [31:0] n_rdata;
    wire [1:0] n_rresp;
    wire n_rlast;
    wire n_rvalid;
    wire n_rready;
    wire rst_nucleo = rst;
    // ---- bus nativo: sale tal cual
    assign n_awid = nb_awid;
    assign n_awaddr = nb_awaddr;
    assign n_awlen = nb_awlen;
    assign n_awsize = nb_awsize;
    assign n_awburst = nb_awburst;
    assign n_awvalid = nb_awvalid;
    assign nb_awready = n_awready;
    assign n_wdata = nb_wdata;
    assign n_wstrb = nb_wstrb;
    assign n_wlast = nb_wlast;
    assign n_wvalid = nb_wvalid;
    assign nb_wready = n_wready;
    assign nb_bid = n_bid;
    assign nb_bresp = n_bresp;
    assign nb_bvalid = n_bvalid;
    assign n_bready = nb_bready;
    assign n_arid = nb_arid;
    assign n_araddr = nb_araddr;
    assign n_arlen = nb_arlen;
    assign n_arsize = nb_arsize;
    assign n_arburst = nb_arburst;
    assign n_arvalid = nb_arvalid;
    assign nb_arready = n_arready;
    assign nb_rid = n_rid;
    assign nb_rdata = n_rdata;
    assign nb_rresp = n_rresp;
    assign nb_rlast = n_rlast;
    assign nb_rvalid = n_rvalid;
    assign n_rready = nb_rready;
    assign n_rst = rst_nucleo;

    axi_mem #(.DW(DW), .AW(AW), .IDW(IDW), .PAL(PAL)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .awid(n_awid),
        .awaddr(n_awaddr),
        .awlen(n_awlen),
        .awsize(n_awsize),
        .awburst(n_awburst),
        .awvalid(n_awvalid),
        .awready(n_awready),
        .wdata(n_wdata),
        .wstrb(n_wstrb),
        .wlast(n_wlast),
        .wvalid(n_wvalid),
        .wready(n_wready),
        .bid(n_bid),
        .bresp(n_bresp),
        .bvalid(n_bvalid),
        .bready(n_bready),
        .arid(n_arid),
        .araddr(n_araddr),
        .arlen(n_arlen),
        .arsize(n_arsize),
        .arburst(n_arburst),
        .arvalid(n_arvalid),
        .arready(n_arready),
        .rid(n_rid),
        .rdata(n_rdata),
        .rresp(n_rresp),
        .rlast(n_rlast),
        .rvalid(n_rvalid),
        .rready(n_rready)
    );
endmodule
