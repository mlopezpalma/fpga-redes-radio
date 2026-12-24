// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 14a-avalon-mm: «Divisor entero de 32 bits» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// El núcleo tiene bus avalon: puente en div_puente.v.
module div_wb (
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
    output wire          wb_err_o
);
    wire clk_i = clk;
    wire rst_i = rst;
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
    div_desde_wb desde (.clk(clk_i), .rst(rst_i), .wb_cyc_i(wb_cyc_i), .wb_stb_i(wb_stb_i), .wb_we_i(wb_we_i), .wb_adr_i(wb_adr_i), .wb_sel_i(wb_sel_i), .wb_dat_i(wb_dat_i), .wb_dat_o(wb_dat_o), .wb_ack_o(wb_ack_o), .wb_err_o(wb_err_o),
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
