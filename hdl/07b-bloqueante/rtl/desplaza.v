// Registro de desplazamiento de tres etapas con asignación no bloqueante.
// y[n] = x[n-3]
module desplaza #(parameter W = 8) (
  input  wire         clk,
  input  wire         rst,
  input  wire [W-1:0] x,
  output wire [W-1:0] y
);
  reg [W-1:0] q1, q2, q3;
  always @(posedge clk) begin
    if (rst) begin
      q1 <= 0; q2 <= 0; q3 <= 0;
    end else begin
      q1 <= x;      // todas leen el valor de antes del flanco
      q2 <= q1;
      q3 <= q2;
    end
  end
  assign y = q3;
endmodule
