// Dos bloques con asignación bloqueante en el mismo flanco: una carrera.
// La síntesis ve dos registros (y[n] = x[n-2]); el simulador ejecuta
// los bloques en el orden que quiera, y puede dar y[n] = x[n-1].
module carrera #(parameter W = 8) (
  input  wire         clk,
  input  wire         rst,
  input  wire [W-1:0] x,
  output wire [W-1:0] y
);
  reg [W-1:0] a, b;
  always @(posedge clk)
    if (rst) a = 0;
    else     a = x;
  always @(posedge clk)
    if (rst) b = 0;
    else     b = a;
  assign y = b;
endmodule
