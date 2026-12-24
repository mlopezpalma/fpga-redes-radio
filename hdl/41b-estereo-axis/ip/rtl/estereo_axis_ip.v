// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 41b-estereo-axis: la IP «Acelerador estéreo con AXI» sin bus: el bus nativo del núcleo (nb_*), flujos e interrupción alrededor del
// núcleo estereo_axis. Los envoltorios estereo_axis_axi, estereo_axis_avalon y estereo_axis_wb le ponen el bus.
// El bus nativo (axi4lite) sale tal cual; los envoltorios de otro bus le ponen un puente.
module estereo_axis_ip (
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
    input  wire          nb_rready,
    input  wire          s_par_valid,
    output wire          s_par_ready,
    input  wire [15:0]   s_par_data,
    input  wire          s_par_last,
    output wire          m_disp_valid,
    input  wire          m_disp_ready,
    output wire [15:0]   m_disp_data,
    output wire          m_disp_last
);
    localparam ANCHO = 160;
    localparam ALTO = 120;
    localparam D = 16;
    localparam FW = 5;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_s_axis_tdata;
    wire n_s_axis_tvalid;
    wire n_s_axis_tready;
    wire n_s_axis_tlast;
    wire [15:0] n_m_axis_tdata;
    wire n_m_axis_tvalid;
    wire n_m_axis_tready;
    wire n_m_axis_tlast;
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
    // ---- flujo de entrada par
    assign s_par_ready = (n_s_axis_tready);
    assign n_s_axis_tvalid = s_par_valid & s_par_ready;
    assign n_s_axis_tdata = s_par_data[15:0];
    assign n_s_axis_tlast = s_par_last;
    // ---- flujo de salida disp
    wire [15:0] e_disp = n_m_axis_tdata;
    wire [15:0] d_disp = e_disp;
    assign m_disp_valid = n_m_axis_tvalid;
    assign n_m_axis_tready = m_disp_ready;
    assign m_disp_data = d_disp;
    assign m_disp_last = n_m_axis_tlast;

    estereo_axis #(.ANCHO(ANCHO), .ALTO(ALTO), .D(D), .FW(FW)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .s_axis_tdata(n_s_axis_tdata),
        .s_axis_tvalid(n_s_axis_tvalid),
        .s_axis_tready(n_s_axis_tready),
        .s_axis_tlast(n_s_axis_tlast),
        .m_axis_tdata(n_m_axis_tdata),
        .m_axis_tvalid(n_m_axis_tvalid),
        .m_axis_tready(n_m_axis_tready),
        .m_axis_tlast(n_m_axis_tlast),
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
