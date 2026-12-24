// El mismo registro con asignación bloqueante: cada línea ve la anterior.
// q3 recibe x en el mismo flanco: y[n] = x[n-1], en simulación y en síntesis.
module desplaza_bloq #(parameter W = 8) (
  input  wire         clk,
  input  wire         rst,
  input  wire [W-1:0] x,
  output wire [W-1:0] y
);
  reg [W-1:0] q1, q2, q3;
  always @(posedge clk) begin
    if (rst) begin
      q1 = 0; q2 = 0; q3 = 0;
    end else begin
      q1 = x;       // q1 cambia ya
      q2 = q1;      // y q2 lee el q1 nuevo, que es x
      q3 = q2;
    end
  end
  assign y = q3;
endmodule
