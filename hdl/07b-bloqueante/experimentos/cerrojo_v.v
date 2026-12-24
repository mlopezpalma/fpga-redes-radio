// Lógica combinacional incompleta en Verilog-2005: sin else, q debe recordar
// su valor y la síntesis infiere un cerrojo (latch) sin avisar como error.
module cerrojo_v (input wire en, input wire [3:0] d, output reg [3:0] q);
  always @* begin
    if (en) q = d;
  end
endmodule
