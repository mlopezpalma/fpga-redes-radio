module prioridad #(parameter N=4) (
  input  clk,
  input  rst,
  input [N-1:0] req,
  output reg [N-1:0] gnt
);

reg [N-1:0] gnt_reg;

always @(posedge clk)
begin
  if (rst)
    gnt_reg <= 0;
  else
    gnt_reg <= req & -req;
end

assign gnt = gnt_reg;

endmodule
