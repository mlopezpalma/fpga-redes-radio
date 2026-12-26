module prioridad #(
  parameter N = 4
) (
  input clk,
  input rst, // activo alto
  input [N-1:0] req,
  output reg [N-1:0] gnt
);

reg [N-1:0] gnt_reg;

always @ (posedge clk)
  if (rst)
    gnt <= 0;
  else
    gnt <= req & -req;

assign gnt_reg = gnt;

endmodule
