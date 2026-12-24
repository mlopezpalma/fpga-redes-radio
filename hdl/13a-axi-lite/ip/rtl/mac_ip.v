// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 13a-axi-lite: la IP «Multiplicador-acumulador AXI4-Lite» sin bus: el bus nativo del núcleo (nb_*), flujos e interrupción alrededor del
// núcleo axi_lite_mac. Los envoltorios mac_axi, mac_avalon y mac_wb le ponen el bus.
// El bus nativo (axi4lite) sale tal cual; los envoltorios de otro bus le ponen un puente.
module mac_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire [4:0]    nb_awaddr,
    input  wire          nb_awvalid,
    output wire          nb_awready,
    input  wire [31:0]   nb_wdata,
    input  wire [3:0]    nb_wstrb,
    input  wire          nb_wvalid,
    output wire          nb_wready,
    output wire [1:0]    nb_bresp,
    output wire          nb_bvalid,
    input  wire          nb_bready,
    input  wire [4:0]    nb_araddr,
    input  wire          nb_arvalid,
    output wire          nb_arready,
    output wire [31:0]   nb_rdata,
    output wire [1:0]    nb_rresp,
    output wire          nb_rvalid,
    input  wire          nb_rready
);
    localparam AW = 5;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [4:0] n_s_axi_awaddr;
    wire n_s_axi_awvalid;
    wire n_s_axi_awready;
    wire [31:0] n_s_axi_wdata;
    wire [3:0] n_s_axi_wstrb;
    wire n_s_axi_wvalid;
    wire n_s_axi_wready;
    wire [1:0] n_s_axi_bresp;
    wire n_s_axi_bvalid;
    wire n_s_axi_bready;
    wire [4:0] n_s_axi_araddr;
    wire n_s_axi_arvalid;
    wire n_s_axi_arready;
    wire [31:0] n_s_axi_rdata;
    wire [1:0] n_s_axi_rresp;
    wire n_s_axi_rvalid;
    wire n_s_axi_rready;
    wire rst_nucleo = rst;
    // ---- bus nativo: sale tal cual
    assign n_s_axi_awaddr = nb_awaddr;
    assign n_s_axi_awvalid = nb_awvalid;
    assign nb_awready = n_s_axi_awready;
    assign n_s_axi_wdata = nb_wdata;
    assign n_s_axi_wstrb = nb_wstrb;
    assign n_s_axi_wvalid = nb_wvalid;
    assign nb_wready = n_s_axi_wready;
    assign nb_bresp = n_s_axi_bresp;
    assign nb_bvalid = n_s_axi_bvalid;
    assign n_s_axi_bready = nb_bready;
    assign n_s_axi_araddr = nb_araddr;
    assign n_s_axi_arvalid = nb_arvalid;
    assign nb_arready = n_s_axi_arready;
    assign nb_rdata = n_s_axi_rdata;
    assign nb_rresp = n_s_axi_rresp;
    assign nb_rvalid = n_s_axi_rvalid;
    assign n_s_axi_rready = nb_rready;
    assign n_rst = rst_nucleo;

    axi_lite_mac #(.AW(AW)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .s_axi_awaddr(n_s_axi_awaddr),
        .s_axi_awvalid(n_s_axi_awvalid),
        .s_axi_awready(n_s_axi_awready),
        .s_axi_wdata(n_s_axi_wdata),
        .s_axi_wstrb(n_s_axi_wstrb),
        .s_axi_wvalid(n_s_axi_wvalid),
        .s_axi_wready(n_s_axi_wready),
        .s_axi_bresp(n_s_axi_bresp),
        .s_axi_bvalid(n_s_axi_bvalid),
        .s_axi_bready(n_s_axi_bready),
        .s_axi_araddr(n_s_axi_araddr),
        .s_axi_arvalid(n_s_axi_arvalid),
        .s_axi_arready(n_s_axi_arready),
        .s_axi_rdata(n_s_axi_rdata),
        .s_axi_rresp(n_s_axi_rresp),
        .s_axi_rvalid(n_s_axi_rvalid),
        .s_axi_rready(n_s_axi_rready)
    );
endmodule
