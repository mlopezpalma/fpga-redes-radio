// Ejercicio 9.9: árbitro de prioridad fija (gana el índice más bajo).
module prioridad #(parameter N = 4) (
  input  wire         clk,
  input  wire         rst,
  input  wire [N-1:0] req,
  output reg  [N-1:0] gnt
);
  // req & -req aísla el uno más bajo: un sumador y N puertas AND
  wire [N-1:0] menor = req & (~req + 1'b1);
  always @(posedge clk)
    if (rst) gnt <= 0;
    else     gnt <= menor;
endmodule
