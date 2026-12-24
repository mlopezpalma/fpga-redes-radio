// Envoltorio de prueba: el mismo modulador con ORDEN = 1.
module sigma_delta_o1 (
  input  wire               clk,
  input  wire               rst,
  input  wire signed [15:0] x,
  output wire               y
);
  sigma_delta #(.W(16), .ORDEN(1), .G(5)) u (.clk(clk), .rst(rst), .x(x), .y(y));
endmodule
