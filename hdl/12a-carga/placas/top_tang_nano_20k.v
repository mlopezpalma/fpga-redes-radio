// 12a-carga en la Tang Nano 20K con las patillas de hdl/06a-barrido/placas:
// reloj de 27 MHz, S1 reinicia, S2 repite la prueba; los 6 LED (activos a 0)
// muestran los 6 bits bajos de la firma cuando la carga se para.
module top_tang_nano_20k (
    input  wire       clk,
    input  wire       s1,
    input  wire       s2,
    output wire [5:0] leds_n
);
    wire rst0, fin;
    wire [15:0] firma;
    arranque a (.clk(clk), .pulsado(s1), .rst(rst0));
    carga #(.K(16), .CICLOS(65536)) u (
        .clk(clk), .rst(rst0 | s2), .firma(firma), .fin(fin));
    assign leds_n = fin ? ~firma[5:0] : 6'b111111;
endmodule
