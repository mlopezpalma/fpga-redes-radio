// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 41b-estereo-axis: «Acelerador estéreo con AXI» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// El núcleo tiene bus axi4lite: puente en estereo_axis_puente.v.
module estereo_axis_wb (
    input  wire          clk,
    input  wire          rst,   // síncrono, alto
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [2:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output wire [31:0]   wb_dat_o,
    output wire          wb_ack_o,
    output wire          wb_err_o,
    input  wire [15:0]   sink_par_data,
    input  wire          sink_par_valid,
    output wire          sink_par_ready,
    input  wire          sink_par_first,
    input  wire          sink_par_last,
    output wire [15:0]   source_disp_data,
    output wire          source_disp_valid,
    input  wire          source_disp_ready,
    output wire          source_disp_first,
    output wire          source_disp_last
);
    wire clk_i = clk;
    wire rst_i = rst;
    wire [4:0]    nb_awaddr;
    wire          nb_awvalid;
    wire          nb_awready;
    wire [31:0]   nb_wdata;
    wire [3:0]    nb_wstrb;
    wire          nb_wvalid;
    wire          nb_wready;
    wire [1:0]    nb_bresp;
    wire          nb_bvalid;
    wire          nb_bready;
    wire [4:0]    nb_araddr;
    wire          nb_arvalid;
    wire          nb_arready;
    wire [31:0]   nb_rdata;
    wire [1:0]    nb_rresp;
    wire          nb_rvalid;
    wire          nb_rready;
    // puente: el bus del envoltorio → petición → el bus nativo del núcleo
    wire q_val, q_listo, q_esc, r_val, r_err;
    wire [2:0]    q_adr;
    wire [31:0] q_dat, r_dat;
    wire [3:0] q_sel;
    estereo_axis_desde_wb desde (.clk(clk_i), .rst(rst_i), .wb_cyc_i(wb_cyc_i), .wb_stb_i(wb_stb_i), .wb_we_i(wb_we_i), .wb_adr_i(wb_adr_i), .wb_sel_i(wb_sel_i), .wb_dat_i(wb_dat_i), .wb_dat_o(wb_dat_o), .wb_ack_o(wb_ack_o), .wb_err_o(wb_err_o),
        .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err));
    estereo_axis_hacia_axi hacia (.clk(clk_i), .rst(rst_i), .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err),
        .m_awaddr(nb_awaddr), .m_awvalid(nb_awvalid), .m_awready(nb_awready), .m_wdata(nb_wdata), .m_wstrb(nb_wstrb), .m_wvalid(nb_wvalid), .m_wready(nb_wready), .m_bresp(nb_bresp), .m_bvalid(nb_bvalid), .m_bready(nb_bready), .m_araddr(nb_araddr), .m_arvalid(nb_arvalid), .m_arready(nb_arready), .m_rdata(nb_rdata), .m_rresp(nb_rresp), .m_rvalid(nb_rvalid), .m_rready(nb_rready));
    // la primera palabra tras un último
    reg pr_source_disp_data;
    assign source_disp_first = pr_source_disp_data;
    always @(posedge clk_i)
        if (rst_i) pr_source_disp_data <= 1'b1;
        else if (source_disp_valid & source_disp_ready) pr_source_disp_data <= source_disp_last;
    estereo_axis_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_awaddr(nb_awaddr), .nb_awvalid(nb_awvalid),
        .nb_awready(nb_awready), .nb_wdata(nb_wdata), .nb_wstrb(nb_wstrb), .nb_wvalid(nb_wvalid),
        .nb_wready(nb_wready), .nb_bresp(nb_bresp), .nb_bvalid(nb_bvalid), .nb_bready(nb_bready),
        .nb_araddr(nb_araddr), .nb_arvalid(nb_arvalid), .nb_arready(nb_arready), .nb_rdata(nb_rdata),
        .nb_rresp(nb_rresp), .nb_rvalid(nb_rvalid), .nb_rready(nb_rready),
        .s_par_valid(sink_par_valid), .s_par_ready(sink_par_ready), .s_par_data(sink_par_data),
        .s_par_last(sink_par_last), .m_disp_valid(source_disp_valid),
        .m_disp_ready(source_disp_ready), .m_disp_data(source_disp_data),
        .m_disp_last(source_disp_last)
    );
endmodule
