// Árbitro de turno rotatorio (round-robin) de N peticiones (Verilog-2005).
// Misma entidad y mismo comportamiento ciclo a ciclo que arbitro.v.
module arbitro #(
  parameter N = 4
) (
  input clk,
  input rst,                  // síncrono, activo alto
  input [N-1:0] req,
  output reg [N-1:0] gnt
);
  reg [3:0] ptr;  // quién tiene la prioridad

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      ptr <= 4'b0;
    end else begin
      reg idx, j;
      wire hay = 0;
      for (idx = N-1; idx >= 0; idx = idx - 1) begin
        j = ptr + idx;
        if (j >= N) j = j - N;
        if (req[j]) begin
          idx = j;
          hay = 1;
        end
      end
      gnt <= {N{1'b0}};
      if (hay) begin
        gnt[idx] <= 1;
        ptr <= (idx == N-1) ? 4'b0 : idx + 1;
      end
    end
  end
endmodule
