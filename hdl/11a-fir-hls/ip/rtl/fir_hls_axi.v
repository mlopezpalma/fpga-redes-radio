// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 11a-fir-hls: «FIR de 16 tomas (Vitis HLS)» con AXI4-Lite (s_axi) y AXI4-Stream.
// El bus es el nativo del núcleo.
module fir_hls_axi (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi:s_axis_x:m_axis_y, ASSOCIATED_RESET aresetn" *)
    input  wire          aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire          aresetn,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWADDR" *)
    (* X_INTERFACE_PARAMETER = "PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 4" *)
    input  wire [3:0]    s_axi_awaddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWVALID" *)
    input  wire          s_axi_awvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWREADY" *)
    output wire          s_axi_awready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WDATA" *)
    input  wire [31:0]   s_axi_wdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WSTRB" *)
    input  wire [3:0]    s_axi_wstrb,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WVALID" *)
    input  wire          s_axi_wvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WREADY" *)
    output wire          s_axi_wready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BRESP" *)
    output wire [1:0]    s_axi_bresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BVALID" *)
    output wire          s_axi_bvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BREADY" *)
    input  wire          s_axi_bready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARADDR" *)
    input  wire [3:0]    s_axi_araddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARVALID" *)
    input  wire          s_axi_arvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARREADY" *)
    output wire          s_axi_arready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RDATA" *)
    output wire [31:0]   s_axi_rdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RRESP" *)
    output wire [1:0]    s_axi_rresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RVALID" *)
    output wire          s_axi_rvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RREADY" *)
    input  wire          s_axi_rready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 0, TDATA_NUM_BYTES 2" *)
    input  wire [15:0]   s_axis_x_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x TVALID" *)
    input  wire          s_axis_x_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x TREADY" *)
    output wire          s_axis_x_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 0, TDATA_NUM_BYTES 2" *)
    output wire [15:0]   m_axis_y_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y TVALID" *)
    output wire          m_axis_y_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y TREADY" *)
    input  wire          m_axis_y_tready,
    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire          irq
);
    wire clk_i = aclk;
    wire rst_i = ~aresetn;
    wire [3:0]    nb_awaddr;
    wire          nb_awvalid;
    wire          nb_awready;
    wire [31:0]   nb_wdata;
    wire [3:0]    nb_wstrb;
    wire          nb_wvalid;
    wire          nb_wready;
    wire [1:0]    nb_bresp;
    wire          nb_bvalid;
    wire          nb_bready;
    wire [3:0]    nb_araddr;
    wire          nb_arvalid;
    wire          nb_arready;
    wire [31:0]   nb_rdata;
    wire [1:0]    nb_rresp;
    wire          nb_rvalid;
    wire          nb_rready;
    // el bus del envoltorio es el del núcleo
    assign nb_awaddr = s_axi_awaddr;
    assign nb_awvalid = s_axi_awvalid;
    assign s_axi_awready = nb_awready;
    assign nb_wdata = s_axi_wdata;
    assign nb_wstrb = s_axi_wstrb;
    assign nb_wvalid = s_axi_wvalid;
    assign s_axi_wready = nb_wready;
    assign s_axi_bresp = nb_bresp;
    assign s_axi_bvalid = nb_bvalid;
    assign nb_bready = s_axi_bready;
    assign nb_araddr = s_axi_araddr;
    assign nb_arvalid = s_axi_arvalid;
    assign s_axi_arready = nb_arready;
    assign s_axi_rdata = nb_rdata;
    assign s_axi_rresp = nb_rresp;
    assign s_axi_rvalid = nb_rvalid;
    assign nb_rready = s_axi_rready;
    fir_hls_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_awaddr(nb_awaddr), .nb_awvalid(nb_awvalid),
        .nb_awready(nb_awready), .nb_wdata(nb_wdata), .nb_wstrb(nb_wstrb), .nb_wvalid(nb_wvalid),
        .nb_wready(nb_wready), .nb_bresp(nb_bresp), .nb_bvalid(nb_bvalid), .nb_bready(nb_bready),
        .nb_araddr(nb_araddr), .nb_arvalid(nb_arvalid), .nb_arready(nb_arready), .nb_rdata(nb_rdata),
        .nb_rresp(nb_rresp), .nb_rvalid(nb_rvalid), .nb_rready(nb_rready),
        .s_x_valid(s_axis_x_tvalid), .s_x_ready(s_axis_x_tready), .s_x_data(s_axis_x_tdata),
        .m_y_valid(m_axis_y_tvalid), .m_y_ready(m_axis_y_tready), .m_y_data(m_axis_y_tdata),
        .irq(irq)
    );
endmodule
