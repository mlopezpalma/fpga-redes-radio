// Árbitro de turno rotatorio (round-robin) de N peticiones.
// Misma entidad y mismo comportamiento ciclo a ciclo que arbitro.v.

module arbitro #(
  parameter N = 4
) (
  input wire clk,
  input wire rst,                  // síncrono, activo alto
  input wire [N-1:0] req,
  output reg [N-1:0] gnt
);

  reg [N-1:0] ptr = 0;

  always @(posedge clk) begin
    if (rst) begin
      ptr <= 0;
    end else begin
      reg idx = 0;
      reg hay = 0;
      for (integer k = N-1; k >= 0; k = k - 1) begin
        reg j = ptr + k;
        if (j >= N) j = j - N;         // módulo N sin divisor
        if (req[j]) begin
          idx = j;
          hay = 1;
        end
      end
      gnt <= 0;
      if (hay) begin
        gnt[idx] <= 1;
        ptr <= 0 when (idx == N-1) else idx + 1;
      end
    end
  end

endmodule
