// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 20a-esclavo-axi: «Memoria AXI4 de 256 palabras» con AXI4-Lite (s_axi) y AXI4-Stream.
// El bus es el nativo del núcleo.
module mem_axi4_axi (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi, ASSOCIATED_RESET aresetn" *)
    input  wire          aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire          aresetn,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWID" *)
    (* X_INTERFACE_PARAMETER = "PROTOCOL AXI4, DATA_WIDTH 32, ADDR_WIDTH 10, ID_WIDTH 4" *)
    input  wire [3:0]    s_axi_awid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWADDR" *)
    input  wire [9:0]    s_axi_awaddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWLEN" *)
    input  wire [7:0]    s_axi_awlen,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWSIZE" *)
    input  wire [2:0]    s_axi_awsize,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWBURST" *)
    input  wire [1:0]    s_axi_awburst,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWVALID" *)
    input  wire          s_axi_awvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWREADY" *)
    output wire          s_axi_awready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WDATA" *)
    input  wire [31:0]   s_axi_wdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WSTRB" *)
    input  wire [3:0]    s_axi_wstrb,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WLAST" *)
    input  wire          s_axi_wlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WVALID" *)
    input  wire          s_axi_wvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WREADY" *)
    output wire          s_axi_wready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BID" *)
    output wire [3:0]    s_axi_bid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BRESP" *)
    output wire [1:0]    s_axi_bresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BVALID" *)
    output wire          s_axi_bvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BREADY" *)
    input  wire          s_axi_bready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARID" *)
    input  wire [3:0]    s_axi_arid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARADDR" *)
    input  wire [9:0]    s_axi_araddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARLEN" *)
    input  wire [7:0]    s_axi_arlen,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARSIZE" *)
    input  wire [2:0]    s_axi_arsize,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARBURST" *)
    input  wire [1:0]    s_axi_arburst,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARVALID" *)
    input  wire          s_axi_arvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARREADY" *)
    output wire          s_axi_arready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RID" *)
    output wire [3:0]    s_axi_rid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RDATA" *)
    output wire [31:0]   s_axi_rdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RRESP" *)
    output wire [1:0]    s_axi_rresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RLAST" *)
    output wire          s_axi_rlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RVALID" *)
    output wire          s_axi_rvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RREADY" *)
    input  wire          s_axi_rready
);
    wire clk_i = aclk;
    wire rst_i = ~aresetn;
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
    // el bus del envoltorio es el del núcleo
    assign nb_awid = s_axi_awid;
    assign nb_awaddr = s_axi_awaddr;
    assign nb_awlen = s_axi_awlen;
    assign nb_awsize = s_axi_awsize;
    assign nb_awburst = s_axi_awburst;
    assign nb_awvalid = s_axi_awvalid;
    assign s_axi_awready = nb_awready;
    assign nb_wdata = s_axi_wdata;
    assign nb_wstrb = s_axi_wstrb;
    assign nb_wlast = s_axi_wlast;
    assign nb_wvalid = s_axi_wvalid;
    assign s_axi_wready = nb_wready;
    assign s_axi_bid = nb_bid;
    assign s_axi_bresp = nb_bresp;
    assign s_axi_bvalid = nb_bvalid;
    assign nb_bready = s_axi_bready;
    assign nb_arid = s_axi_arid;
    assign nb_araddr = s_axi_araddr;
    assign nb_arlen = s_axi_arlen;
    assign nb_arsize = s_axi_arsize;
    assign nb_arburst = s_axi_arburst;
    assign nb_arvalid = s_axi_arvalid;
    assign s_axi_arready = nb_arready;
    assign s_axi_rid = nb_rid;
    assign s_axi_rdata = nb_rdata;
    assign s_axi_rresp = nb_rresp;
    assign s_axi_rlast = nb_rlast;
    assign s_axi_rvalid = nb_rvalid;
    assign nb_rready = s_axi_rready;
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
