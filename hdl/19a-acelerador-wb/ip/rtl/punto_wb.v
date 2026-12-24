// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 19a-acelerador-wb: «Producto escalar int8 por Wishbone» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// El bus es el nativo del núcleo.
module punto_wb (
    input  wire          clk,
    input  wire          rst,   // síncrono, alto
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [2:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output wire [31:0]   wb_dat_o,
    output wire          wb_ack_o
);
    wire clk_i = clk;
    wire rst_i = rst;
    wire          nb_cyc_i;
    wire          nb_stb_i;
    wire          nb_we_i;
    wire [2:0]    nb_adr_i;
    wire [3:0]    nb_sel_i;
    wire [31:0]   nb_dat_i;
    wire [31:0]   nb_dat_o;
    wire          nb_ack_o;
    // el bus del envoltorio es el del núcleo
    assign nb_cyc_i = wb_cyc_i;
    assign nb_stb_i = wb_stb_i;
    assign nb_we_i = wb_we_i;
    assign nb_adr_i = wb_adr_i;
    assign nb_sel_i = wb_sel_i;
    assign nb_dat_i = wb_dat_i;
    assign wb_dat_o = nb_dat_o;
    assign wb_ack_o = nb_ack_o;
    punto_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_cyc_i(nb_cyc_i), .nb_stb_i(nb_stb_i), .nb_we_i(nb_we_i),
        .nb_adr_i(nb_adr_i), .nb_sel_i(nb_sel_i), .nb_dat_i(nb_dat_i), .nb_dat_o(nb_dat_o),
        .nb_ack_o(nb_ack_o)
    );
endmodule
