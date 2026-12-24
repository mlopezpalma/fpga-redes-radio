module arbitro #(
  parameter int N = 4
) (
  input wire clk,
  input wire rst,                  // síncrono, activo alto
  input wire [N-1:0] req,
  output reg [N-1:0] gnt
);
  reg [3:0] ptr;  // quién tiene la prioridad

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      ptr <= 4'b0;
    end else begin
      wire [2*N-2:0] j;
      wire idx;
      wire hay;

      assign idx = 0;
      assign hay = 0;

      for (genvar k = N-1; k >= 0; k=k-1) begin : loop_k
        assign j = ptr + k;
        if (j >= N) begin
          assign j = j - N;                     // módulo N sin divisor
        end

        if (req[j]) begin
          assign idx = j;
          assign hay = 1'b1;
        end
      end : loop_k

      gnt <= 4'b0;

      if (hay) begin
        gnt[idx] <= 1'b1;
        ptr <= 4'b0 when (idx == N-1) else idx + 1;
      end
    end
  end
endmodule
