// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 11a-fir-hls: la IP «FIR de 16 tomas (Vitis HLS)» sin bus: el bus nativo del núcleo (nb_*), flujos e interrupción alrededor del
// núcleo fir_hls_hls. Los envoltorios fir_hls_axi, fir_hls_avalon y fir_hls_wb le ponen el bus.
// El bus nativo (axi4lite) sale tal cual; los envoltorios de otro bus le ponen un puente.
module fir_hls_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire [3:0]    nb_awaddr,
    input  wire          nb_awvalid,
    output wire          nb_awready,
    input  wire [31:0]   nb_wdata,
    input  wire [3:0]    nb_wstrb,
    input  wire          nb_wvalid,
    output wire          nb_wready,
    output wire [1:0]    nb_bresp,
    output wire          nb_bvalid,
    input  wire          nb_bready,
    input  wire [3:0]    nb_araddr,
    input  wire          nb_arvalid,
    output wire          nb_arready,
    output wire [31:0]   nb_rdata,
    output wire [1:0]    nb_rresp,
    output wire          nb_rvalid,
    input  wire          nb_rready,
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [15:0]   s_x_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data,
    output wire          irq
);
    // un hilo por puerto del núcleo
    wire n_ap_rst_n;
    wire [15:0] n_x_TDATA;
    wire n_x_TVALID;
    wire n_x_TREADY;
    wire [15:0] n_y_TDATA;
    wire n_y_TVALID;
    wire n_y_TREADY;
    wire n_s_axi_control_AWVALID;
    wire n_s_axi_control_AWREADY;
    wire [3:0] n_s_axi_control_AWADDR;
    wire n_s_axi_control_WVALID;
    wire n_s_axi_control_WREADY;
    wire [31:0] n_s_axi_control_WDATA;
    wire [3:0] n_s_axi_control_WSTRB;
    wire n_s_axi_control_ARVALID;
    wire n_s_axi_control_ARREADY;
    wire [3:0] n_s_axi_control_ARADDR;
    wire n_s_axi_control_RVALID;
    wire n_s_axi_control_RREADY;
    wire [31:0] n_s_axi_control_RDATA;
    wire [1:0] n_s_axi_control_RRESP;
    wire n_s_axi_control_BVALID;
    wire n_s_axi_control_BREADY;
    wire [1:0] n_s_axi_control_BRESP;
    wire n_interrupt;
    wire rst_nucleo = rst;
    // ---- bus nativo: sale tal cual
    assign n_s_axi_control_AWADDR = nb_awaddr;
    assign n_s_axi_control_AWVALID = nb_awvalid;
    assign nb_awready = n_s_axi_control_AWREADY;
    assign n_s_axi_control_WDATA = nb_wdata;
    assign n_s_axi_control_WSTRB = nb_wstrb;
    assign n_s_axi_control_WVALID = nb_wvalid;
    assign nb_wready = n_s_axi_control_WREADY;
    assign nb_bresp = n_s_axi_control_BRESP;
    assign nb_bvalid = n_s_axi_control_BVALID;
    assign n_s_axi_control_BREADY = nb_bready;
    assign n_s_axi_control_ARADDR = nb_araddr;
    assign n_s_axi_control_ARVALID = nb_arvalid;
    assign nb_arready = n_s_axi_control_ARREADY;
    assign nb_rdata = n_s_axi_control_RDATA;
    assign nb_rresp = n_s_axi_control_RRESP;
    assign nb_rvalid = n_s_axi_control_RVALID;
    assign n_s_axi_control_RREADY = nb_rready;
    assign n_ap_rst_n = ~rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = (n_x_TREADY);
    assign n_x_TVALID = s_x_valid & s_x_ready;
    assign n_x_TDATA = s_x_data[15:0];
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y_TDATA;
    wire [15:0] d_y = $signed(e_y);
    assign m_y_valid = n_y_TVALID;
    assign n_y_TREADY = m_y_ready;
    assign m_y_data = d_y;
    assign irq = n_interrupt;

    fir_hls_hls nucleo (
        .ap_clk(clk),
        .ap_rst_n(n_ap_rst_n),
        .x_TDATA(n_x_TDATA),
        .x_TVALID(n_x_TVALID),
        .x_TREADY(n_x_TREADY),
        .y_TDATA(n_y_TDATA),
        .y_TVALID(n_y_TVALID),
        .y_TREADY(n_y_TREADY),
        .s_axi_control_AWVALID(n_s_axi_control_AWVALID),
        .s_axi_control_AWREADY(n_s_axi_control_AWREADY),
        .s_axi_control_AWADDR(n_s_axi_control_AWADDR),
        .s_axi_control_WVALID(n_s_axi_control_WVALID),
        .s_axi_control_WREADY(n_s_axi_control_WREADY),
        .s_axi_control_WDATA(n_s_axi_control_WDATA),
        .s_axi_control_WSTRB(n_s_axi_control_WSTRB),
        .s_axi_control_ARVALID(n_s_axi_control_ARVALID),
        .s_axi_control_ARREADY(n_s_axi_control_ARREADY),
        .s_axi_control_ARADDR(n_s_axi_control_ARADDR),
        .s_axi_control_RVALID(n_s_axi_control_RVALID),
        .s_axi_control_RREADY(n_s_axi_control_RREADY),
        .s_axi_control_RDATA(n_s_axi_control_RDATA),
        .s_axi_control_RRESP(n_s_axi_control_RRESP),
        .s_axi_control_BVALID(n_s_axi_control_BVALID),
        .s_axi_control_BREADY(n_s_axi_control_BREADY),
        .s_axi_control_BRESP(n_s_axi_control_BRESP),
        .interrupt(n_interrupt)
    );
endmodule
