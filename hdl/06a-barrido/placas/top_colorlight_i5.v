// 06a-barrido en la Colorlight i5: reloj de 25 MHz, 6 LED en un módulo PMOD
// del conector pmodc (se encienden a 1), botón K18 (pulsado = 0) y el LED
// del módulo (U16, se enciende a 0) para la pausa.
module top_colorlight_i5 (
    input  wire       clk25,
    input  wire       btn_n,
    output wire [5:0] pmod,
    output wire       led_n
);
    wire rst, pausa;
    arranque a (.clk(clk25), .pulsado(1'b0), .rst(rst));
    barrido #(.N_LED(6), .DIV(2500000), .M(19)) u (
        .clk(clk25), .rst(rst), .boton(~btn_n), .led(pmod), .pausa(pausa));
    assign led_n = ~pausa;
endmodule
