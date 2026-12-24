// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 19a-acelerador-wb: «Producto escalar int8 por Wishbone» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// El núcleo tiene bus wishbone: puente en punto_puente.v.
module punto_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output wire [31:0]   avs_readdata,
    output wire          avs_waitrequest
);
    wire clk_i = clk;
    wire rst_i = reset;
    wire          nb_cyc_i;
    wire          nb_stb_i;
    wire          nb_we_i;
    wire [2:0]    nb_adr_i;
    wire [3:0]    nb_sel_i;
    wire [31:0]   nb_dat_i;
    wire [31:0]   nb_dat_o;
    wire          nb_ack_o;
    // puente: el bus del envoltorio → petición → el bus nativo del núcleo
    wire q_val, q_listo, q_esc, r_val, r_err;
    wire [2:0]    q_adr;
    wire [31:0] q_dat, r_dat;
    wire [3:0] q_sel;
    punto_desde_avalon desde (.clk(clk_i), .rst(rst_i), .avs_address(avs_address), .avs_read(avs_read), .avs_write(avs_write), .avs_writedata(avs_writedata), .avs_byteenable(avs_byteenable), .avs_readdata(avs_readdata), .avs_waitrequest(avs_waitrequest),
        .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err));
    wire [3:0] sel_nativo;
    wire err_nativo;
    assign err_nativo = 1'b0;
    punto_hacia_wb hacia (.clk(clk_i), .rst(rst_i), .q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), .r_val(r_val), .r_dat(r_dat), .r_err(r_err),
        .m_cyc(nb_cyc_i), .m_stb(nb_stb_i), .m_we(nb_we_i), .m_adr(nb_adr_i), .m_sel(sel_nativo),
        .m_dat_w(nb_dat_i), .m_dat_r(nb_dat_o), .m_ack(nb_ack_o), .m_err(err_nativo));
    assign nb_sel_i = sel_nativo;
    punto_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_cyc_i(nb_cyc_i), .nb_stb_i(nb_stb_i), .nb_we_i(nb_we_i),
        .nb_adr_i(nb_adr_i), .nb_sel_i(nb_sel_i), .nb_dat_i(nb_dat_i), .nb_dat_o(nb_dat_o),
        .nb_ack_o(nb_ack_o)
    );
endmodule
