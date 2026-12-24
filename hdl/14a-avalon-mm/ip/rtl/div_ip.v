// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 14a-avalon-mm: la IP «Divisor entero de 32 bits» sin bus: el bus nativo del núcleo (nb_*), flujos e interrupción alrededor del
// núcleo divisor_avalon. Los envoltorios div_axi, div_avalon y div_wb le ponen el bus.
// El bus nativo (avalon) sale tal cual; los envoltorios de otro bus le ponen un puente.
module div_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire [2:0]    nb_address,
    input  wire          nb_read,
    input  wire          nb_write,
    input  wire [31:0]   nb_writedata,
    input  wire [3:0]    nb_byteenable,
    output wire [31:0]   nb_readdata,
    output wire          nb_waitrequest
);
    localparam W = 32;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [2:0] n_avs_address;
    wire n_avs_read;
    wire n_avs_write;
    wire [31:0] n_avs_writedata;
    wire [3:0] n_avs_byteenable;
    wire n_avs_waitrequest;
    wire [31:0] n_avs_readdata;
    wire rst_nucleo = rst;
    // ---- bus nativo: sale tal cual
    assign n_avs_address = nb_address;
    assign n_avs_read = nb_read;
    assign n_avs_write = nb_write;
    assign n_avs_writedata = nb_writedata;
    assign n_avs_byteenable = nb_byteenable;
    assign nb_readdata = n_avs_readdata;
    assign nb_waitrequest = n_avs_waitrequest;
    assign n_rst = rst_nucleo;

    divisor_avalon #(.W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .avs_address(n_avs_address),
        .avs_read(n_avs_read),
        .avs_write(n_avs_write),
        .avs_writedata(n_avs_writedata),
        .avs_byteenable(n_avs_byteenable),
        .avs_waitrequest(n_avs_waitrequest),
        .avs_readdata(n_avs_readdata)
    );
endmodule
