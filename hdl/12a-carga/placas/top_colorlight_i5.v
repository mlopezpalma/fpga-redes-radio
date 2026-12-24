// 12a-carga en la Colorlight i5 con las patillas de hdl/06a-barrido/placas:
// reloj de 25 MHz, el botón K18 repite la prueba; el PMOD de 6 LED muestra
// los 6 bits bajos de la firma y el LED del módulo se enciende al parar.
module top_colorlight_i5 (
    input  wire       clk25,
    input  wire       btn_n,
    output wire [5:0] pmod,
    output wire       led_n
);
    wire rst0, fin;
    wire [15:0] firma;
    arranque a (.clk(clk25), .pulsado(~btn_n), .rst(rst0));
    carga #(.K(16), .CICLOS(65536)) u (
        .clk(clk25), .rst(rst0), .firma(firma), .fin(fin));
    assign pmod  = fin ? firma[5:0] : 6'b000000;
    assign led_n = ~fin;
endmodule
