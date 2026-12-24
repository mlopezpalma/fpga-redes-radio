// Ejercicio 1.10: parpadeo de frecuencia exacta f_clk / (2·M) con un contador
// módulo M. Con 27 MHz y M = 13 500 000, el LED cambia cada 0,5 s: 1 Hz exacto.
module divisor #(
    parameter M = 13500000,
    parameter B = $clog2(M)     // bits del contador
) (
    input  wire clk,
    input  wire rst,
    output reg  led
);
    reg [B-1:0] cuenta;

    always @(posedge clk) begin
        if (rst) begin
            cuenta <= {B{1'b0}};
            led    <= 1'b0;
        end else if (cuenta == M - 1) begin
            cuenta <= {B{1'b0}};
            led    <= ~led;
        end else begin
            cuenta <= cuenta + 1'b1;
        end
    end
endmodule
