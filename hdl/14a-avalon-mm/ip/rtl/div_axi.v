// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 14a-avalon-mm: «Divisor entero de 32 bits» con AXI4-Lite (s_axi) y AXI4-Stream.
// El núcleo tiene bus avalon: puente en div_puente.v.
module div_axi (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi, ASSOCIATED_RESET aresetn" *)
    input  wire          aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire          aresetn,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWADDR" *)
    (* X_INTERFACE_PARAMETER = "PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 5" *)
    input  wire [4:0]    s_axi_awaddr,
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
    input  wire [4:0]    s_axi_araddr,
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
    input  wire          s_axi_rready
);
    wire clk_i = aclk;
    wire rst_i = ~aresetn;
    wire [2:0]    nb_address;
    wire          nb_read;
    wire          nb_write;
    wire [31:0]   nb_writedata;
    wire [3:0]    nb_byteenable;
    wire [31:0]   nb_readdata;
    wire          nb_waitrequest;
    // puente: el bus del envoltorio → petición → el bus nativo del núcleo
    wire q_val, q_listo, q_esc, r_val, r_err;
    wire [2:0]    q_adr;
    wire [31:0] q_dat, r_dat;
    wire [3:0] q_sel;
    div_desde_axi desde (.clk(clk_i), .rst(rst_i), .s_axi_awaddr(s_axi_awaddr), .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready), .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb), .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready), .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid), .s_axi_bready(s_axi_bready), .s_axi_araddr(s_axi_araddr), .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready), .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp), .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready),
        .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err));
    wire [3:0] be_nativo;
    wire espera_nativa, dv_nativo;
    assign espera_nativa = nb_waitrequest;
    assign dv_nativo = 1'b0;
    div_hacia_avalon hacia (.clk(clk_i), .rst(rst_i), .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err),
        .m_address(nb_address), .m_read(nb_read), .m_write(nb_write), .m_writedata(nb_writedata),
        .m_byteenable(be_nativo), .m_readdata(nb_readdata), .m_waitrequest(espera_nativa),
        .m_readdatavalid(dv_nativo));
    assign nb_byteenable = be_nativo;
    div_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_address(nb_address), .nb_read(nb_read), .nb_write(nb_write),
        .nb_writedata(nb_writedata), .nb_byteenable(nb_byteenable), .nb_readdata(nb_readdata),
        .nb_waitrequest(nb_waitrequest)
    );
endmodule
