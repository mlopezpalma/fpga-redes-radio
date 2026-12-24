// Top para la Tang Nano 9K: reloj de 27 MHz, botón S1 como reset y dos LED.
// Los LED de la placa se encienden con un 0 (activos a nivel bajo).
module tang_nano_9k (
    input  wire       clk,      // patilla 52, oscilador de 27 MHz
    input  wire       boton_n,  // patilla 4, S1: vale 0 al pulsarlo
    output wire [1:0] led_n     // patillas 10 y 11
);
    wire parpadeo, respira;
    led_respira #(.N(25), .W(8)) u (
        .clk(clk), .rst(~boton_n),
        .led_parpadeo(parpadeo), .led_respira(respira)
    );
    assign led_n = ~{respira, parpadeo};
endmodule
