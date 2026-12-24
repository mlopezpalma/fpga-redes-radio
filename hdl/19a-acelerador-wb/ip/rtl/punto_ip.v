// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 19a-acelerador-wb: la IP «Producto escalar int8 por Wishbone» sin bus: el bus nativo del núcleo (nb_*), flujos e interrupción alrededor del
// núcleo acelerador_wb. Los envoltorios punto_axi, punto_avalon y punto_wb le ponen el bus.
// El bus nativo (wishbone) sale tal cual; los envoltorios de otro bus le ponen un puente.
module punto_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          nb_cyc_i,
    input  wire          nb_stb_i,
    input  wire          nb_we_i,
    input  wire [2:0]    nb_adr_i,
    input  wire [3:0]    nb_sel_i,
    input  wire [31:0]   nb_dat_i,
    output wire [31:0]   nb_dat_o,
    output wire          nb_ack_o
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_wb_cyc_i;
    wire n_wb_stb_i;
    wire n_wb_we_i;
    wire [2:0] n_wb_adr_i;
    wire [3:0] n_wb_sel_i;
    wire [31:0] n_wb_dat_i;
    wire [31:0] n_wb_dat_o;
    wire n_wb_ack_o;
    wire rst_nucleo = rst;
    // ---- bus nativo: sale tal cual
    assign n_wb_cyc_i = nb_cyc_i;
    assign n_wb_stb_i = nb_stb_i;
    assign n_wb_we_i = nb_we_i;
    assign n_wb_adr_i = nb_adr_i;
    assign n_wb_sel_i = nb_sel_i;
    assign n_wb_dat_i = nb_dat_i;
    assign nb_dat_o = n_wb_dat_o;
    assign nb_ack_o = n_wb_ack_o;
    assign n_rst = rst_nucleo;

    acelerador_wb nucleo (
        .clk(clk),
        .rst(n_rst),
        .wb_cyc_i(n_wb_cyc_i),
        .wb_stb_i(n_wb_stb_i),
        .wb_we_i(n_wb_we_i),
        .wb_adr_i(n_wb_adr_i),
        .wb_sel_i(n_wb_sel_i),
        .wb_dat_i(n_wb_dat_i),
        .wb_dat_o(n_wb_dat_o),
        .wb_ack_o(n_wb_ack_o)
    );
endmodule
