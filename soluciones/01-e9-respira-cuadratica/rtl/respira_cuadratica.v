// Ejercicio 1.9: LED que respira con brillo cuadrático, b²/2^W, para que el ojo
// vea una subida más uniforme. El producto W × W infiere un multiplicador.
module respira_cuadratica #(
    parameter N = 25,
    parameter W = 8
) (
    input  wire clk,
    input  wire rst,
    output reg  led_respira
);
    reg  [N-1:0]   cuenta;
    wire [W-1:0]   rampa  = cuenta[N-2 -: W];
    wire [W-1:0]   brillo = cuenta[N-1] ? ~rampa : rampa;
    wire [2*W-1:0] cuad   = brillo * brillo;          // 2W bits
    wire [W-1:0]   brillo_q = cuad[2*W-1 -: W];       // b² / 2^W

    always @(posedge clk) begin
        if (rst) begin
            cuenta      <= {N{1'b0}};
            led_respira <= 1'b0;
        end else begin
            cuenta      <= cuenta + 1'b1;
            led_respira <= (cuenta[W-1:0] < brillo_q);
        end
    end
endmodule
