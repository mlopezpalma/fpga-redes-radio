// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 22a-registrador-adc: la IP «Registrador de un ADC SPI» sin bus: el bus nativo del núcleo (nb_*), flujos e interrupción alrededor del
// núcleo captura_adc. Los envoltorios registrador_axi, registrador_avalon y registrador_wb le ponen el bus.
// El bus nativo (axi4lite) sale tal cual; los envoltorios de otro bus le ponen un puente.
module registrador_ip (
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
    output wire          m_m_axis_valid,
    input  wire          m_m_axis_ready,
    output wire [15:0]   m_m_axis_data,
    output wire          m_m_axis_last,
    output wire          irq,
    output wire          adc_cs_n,
    output wire          adc_sclk,
    input  wire          adc_sdo
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [4:0] n_s_axi_lite_awaddr;
    wire n_s_axi_lite_awvalid;
    wire n_s_axi_lite_awready;
    wire [31:0] n_s_axi_lite_wdata;
    wire [3:0] n_s_axi_lite_wstrb;
    wire n_s_axi_lite_wvalid;
    wire n_s_axi_lite_wready;
    wire [1:0] n_s_axi_lite_bresp;
    wire n_s_axi_lite_bvalid;
    wire n_s_axi_lite_bready;
    wire [4:0] n_s_axi_lite_araddr;
    wire n_s_axi_lite_arvalid;
    wire n_s_axi_lite_arready;
    wire [31:0] n_s_axi_lite_rdata;
    wire [1:0] n_s_axi_lite_rresp;
    wire n_s_axi_lite_rvalid;
    wire n_s_axi_lite_rready;
    wire [15:0] n_m_axis_tdata;
    wire n_m_axis_tvalid;
    wire n_m_axis_tready;
    wire n_m_axis_tlast;
    wire n_irq;
    wire n_adc_cs_n;
    wire n_adc_sclk;
    wire n_adc_sdo;
    wire rst_nucleo = rst;
    // ---- bus nativo: sale tal cual
    assign n_s_axi_lite_awaddr = nb_awaddr;
    assign n_s_axi_lite_awvalid = nb_awvalid;
    assign nb_awready = n_s_axi_lite_awready;
    assign n_s_axi_lite_wdata = nb_wdata;
    assign n_s_axi_lite_wstrb = nb_wstrb;
    assign n_s_axi_lite_wvalid = nb_wvalid;
    assign nb_wready = n_s_axi_lite_wready;
    assign nb_bresp = n_s_axi_lite_bresp;
    assign nb_bvalid = n_s_axi_lite_bvalid;
    assign n_s_axi_lite_bready = nb_bready;
    assign n_s_axi_lite_araddr = nb_araddr;
    assign n_s_axi_lite_arvalid = nb_arvalid;
    assign nb_arready = n_s_axi_lite_arready;
    assign nb_rdata = n_s_axi_lite_rdata;
    assign nb_rresp = n_s_axi_lite_rresp;
    assign nb_rvalid = n_s_axi_lite_rvalid;
    assign n_s_axi_lite_rready = nb_rready;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida m_axis
    wire [15:0] e_m_axis = n_m_axis_tdata;
    wire [15:0] d_m_axis = e_m_axis;
    assign m_m_axis_valid = n_m_axis_tvalid;
    assign n_m_axis_tready = m_m_axis_ready;
    assign m_m_axis_data = d_m_axis;
    assign m_m_axis_last = n_m_axis_tlast;
    assign irq = n_irq;
    assign adc_cs_n = n_adc_cs_n;
    assign adc_sclk = n_adc_sclk;
    assign n_adc_sdo = adc_sdo;

    captura_adc nucleo (
        .clk(clk),
        .rst(n_rst),
        .s_axi_lite_awaddr(n_s_axi_lite_awaddr),
        .s_axi_lite_awvalid(n_s_axi_lite_awvalid),
        .s_axi_lite_awready(n_s_axi_lite_awready),
        .s_axi_lite_wdata(n_s_axi_lite_wdata),
        .s_axi_lite_wstrb(n_s_axi_lite_wstrb),
        .s_axi_lite_wvalid(n_s_axi_lite_wvalid),
        .s_axi_lite_wready(n_s_axi_lite_wready),
        .s_axi_lite_bresp(n_s_axi_lite_bresp),
        .s_axi_lite_bvalid(n_s_axi_lite_bvalid),
        .s_axi_lite_bready(n_s_axi_lite_bready),
        .s_axi_lite_araddr(n_s_axi_lite_araddr),
        .s_axi_lite_arvalid(n_s_axi_lite_arvalid),
        .s_axi_lite_arready(n_s_axi_lite_arready),
        .s_axi_lite_rdata(n_s_axi_lite_rdata),
        .s_axi_lite_rresp(n_s_axi_lite_rresp),
        .s_axi_lite_rvalid(n_s_axi_lite_rvalid),
        .s_axi_lite_rready(n_s_axi_lite_rready),
        .m_axis_tdata(n_m_axis_tdata),
        .m_axis_tvalid(n_m_axis_tvalid),
        .m_axis_tready(n_m_axis_tready),
        .m_axis_tlast(n_m_axis_tlast),
        .irq(n_irq),
        .adc_cs_n(n_adc_cs_n),
        .adc_sclk(n_adc_sclk),
        .adc_sdo(n_adc_sdo)
    );
endmodule
