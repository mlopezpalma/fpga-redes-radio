// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 14a-avalon-mm: «Divisor entero de 32 bits» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// El bus es el nativo del núcleo.
module div_avalon (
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
    wire [2:0]    nb_address;
    wire          nb_read;
    wire          nb_write;
    wire [31:0]   nb_writedata;
    wire [3:0]    nb_byteenable;
    wire [31:0]   nb_readdata;
    wire          nb_waitrequest;
    // el bus del envoltorio es el del núcleo
    assign nb_address = avs_address;
    assign nb_read = avs_read;
    assign nb_write = avs_write;
    assign nb_writedata = avs_writedata;
    assign nb_byteenable = avs_byteenable;
    assign avs_readdata = nb_readdata;
    assign avs_waitrequest = nb_waitrequest;
    div_ip ip (
        .clk(clk_i), .rst(rst_i), .nb_address(nb_address), .nb_read(nb_read), .nb_write(nb_write),
        .nb_writedata(nb_writedata), .nb_byteenable(nb_byteenable), .nb_readdata(nb_readdata),
        .nb_waitrequest(nb_waitrequest)
    );
endmodule
