// 12a-carga en la iCEBreaker con las patillas de hdl/06a-barrido/placas:
// reloj de 12 MHz, BTN1 reinicia y BTN_N repite la prueba; los 5 LED del
// PMOD 2 muestran los 5 bits bajos de la firma y el rojo se enciende al parar.
module top_icebreaker (
    input  wire CLK,
    input  wire BTN_N,
    input  wire BTN1,
    output wire LED1, LED2, LED3, LED4, LED5,
    output wire LEDR_N
);
    wire rst0, fin;
    wire [15:0] firma;
    arranque a (.clk(CLK), .pulsado(BTN1 | ~BTN_N), .rst(rst0));
    carga #(.K(16), .CICLOS(65536)) u (
        .clk(CLK), .rst(rst0), .firma(firma), .fin(fin));
    assign {LED5, LED4, LED3, LED2, LED1} = fin ? firma[4:0] : 5'b00000;
    assign LEDR_N = ~fin;
endmodule
