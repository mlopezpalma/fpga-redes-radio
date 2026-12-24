// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 41b-estereo-axis: «Acelerador estéreo con AXI» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// El núcleo tiene bus axi4lite: puente en estereo_axis_puente.v.
module estereo_axis_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output wire [31:0]   avs_readdata,
    output wire          avs_waitrequest,
    input  wire [15:0]   asi_par_data,
    input  wire          asi_par_valid,
    output wire          asi_par_ready,
    input  wire          asi_par_startofpacket,
    input  wire          asi_par_endofpacket,
    output wire [15:0]   aso_disp_data,
    output wire          aso_disp_valid,
    input  wire          aso_disp_ready,
    output wire          aso_disp_startofpacket,
    output wire          aso_disp_endofpacket
);
    wire clk_i = clk;
    wire rst_i = reset;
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
    estereo_axis_desde_avalon desde (.clk(clk_i), .rst(rst_i), .avs_address(avs_address), .avs_read(avs_read), .avs_write(avs_write), .avs_writedata(avs_writedata), .avs_byteenable(avs_byteenable), .avs_readdata(avs_readdata), .avs_waitrequest(avs_waitrequest),
        .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err));
    estereo_axis_hacia_axi hacia (.clk(clk_i), .rst(rst_i), .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err),
        .m_awaddr(nb_awaddr), .m_awvalid(nb_awvalid), .m_awready(nb_awready), .m_wdata(nb_wdata), .m_wstrb(nb_wstrb), .m_wvalid(nb_wvalid), .m_wready(nb_wready), .m_bresp(nb_bresp), .m_bvalid(nb_bvalid), .m_bready(nb_bready), .m_araddr(nb_araddr), .m_arvalid(nb_arvalid), .m_arready(nb_arready), .m_rdata(nb_rdata), .m_rresp(nb_rresp), .m_rvalid(nb_rvalid), .m_rready(nb_rready));
    // la primera palabra tras un último
    reg pr_aso_disp_data;
    assign aso_disp_startofpacket = pr_aso_disp_data;
    always @(posedge clk_i)
        if (rst_i) pr_aso_disp_data <= 1'b1;
        else if (aso_disp_valid & aso_disp_ready) pr_aso_disp_data <= aso_disp_endofpacket;
    estereo_axis_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_awaddr(nb_awaddr), .nb_awvalid(nb_awvalid),
        .nb_awready(nb_awready), .nb_wdata(nb_wdata), .nb_wstrb(nb_wstrb), .nb_wvalid(nb_wvalid),
        .nb_wready(nb_wready), .nb_bresp(nb_bresp), .nb_bvalid(nb_bvalid), .nb_bready(nb_bready),
        .nb_araddr(nb_araddr), .nb_arvalid(nb_arvalid), .nb_arready(nb_arready), .nb_rdata(nb_rdata),
        .nb_rresp(nb_rresp), .nb_rvalid(nb_rvalid), .nb_rready(nb_rready),
        .s_par_valid(asi_par_valid), .s_par_ready(asi_par_ready), .s_par_data(asi_par_data),
        .s_par_last(asi_par_endofpacket), .m_disp_valid(aso_disp_valid),
        .m_disp_ready(aso_disp_ready), .m_disp_data(aso_disp_data),
        .m_disp_last(aso_disp_endofpacket)
    );
endmodule
