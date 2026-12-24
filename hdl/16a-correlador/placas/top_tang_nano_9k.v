// La Tang Nano 9K tiene los botones a 0 al pulsar: se invierte S1 (patilla 4).
module top_tang_nano_9k #(parameter UMBRAL = 0) (
    input  wire       clk,
    input  wire       boton_n,
    output wire [1:0] led_n
);
    top_correlador #(.UMBRAL(UMBRAL)) t (
        .clk(clk), .reset_pulsado(1'b0), .ruido(~boton_n), .led_n(led_n));
endmodule
