// 06a-barrido en la Tang Nano 20K: reloj de 27 MHz, 6 LED (se encienden a 0),
// botón de la patilla 87 (pulsado = 1) y reset con el de la patilla 88.
module top_tang_nano_20k (
    input  wire       clk,
    input  wire       s1,           // patilla 88: reset
    input  wire       s2,           // patilla 87: pausa
    output wire [5:0] leds_n
);
    wire rst;
    wire [5:0] led;
    wire pausa;
    arranque a (.clk(clk), .pulsado(s1), .rst(rst));
    barrido #(.N_LED(6), .DIV(2700000), .M(20)) u (
        .clk(clk), .rst(rst), .boton(s2), .led(led), .pausa(pausa));
    assign leds_n = ~led;
endmodule
