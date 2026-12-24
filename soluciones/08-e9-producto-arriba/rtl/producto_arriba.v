// Ejercicio 9: producto Q(W-F).F con empates hacia arriba y saturación.
module producto_arriba #(parameter W = 16, parameter F = 15) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] a,
  input  wire signed [W-1:0] b,
  output reg  signed [W-1:0] y
);
  reg signed [2*W-1:0] p;
  always @(posedge clk)
    p <= rst ? 0 : a * b;

  wire signed [2*W:0]   r = p + (1 <<< (F - 1));   // medio LSB
  wire signed [2*W-F:0] q = r >>> F;
  localparam signed [W-1:0] MAX = {1'b0, {(W-1){1'b1}}};
  localparam signed [W-1:0] MIN = {1'b1, {(W-1){1'b0}}};
  always @(posedge clk)
    if (rst)          y <= 0;
    else if (q > MAX) y <= MAX;
    else if (q < MIN) y <= MIN;
    else              y <= q[W-1:0];
endmodule
