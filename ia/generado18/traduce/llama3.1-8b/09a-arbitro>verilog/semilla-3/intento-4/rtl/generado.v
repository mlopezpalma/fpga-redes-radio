module arbitro (
  input clk,
  input rst,                  // síncrono, activo alto
  input [N-1:0] req,
  output reg [N-1:0] gnt
);

parameter N = 4;  // valor por defecto

reg [N-1:0] ptr;  // quién tiene la prioridad
reg hay;

initial begin
  req <= $readmemh("arbitro.hex");
end

always @(posedge clk)
begin
  if (rst) begin
    ptr <= 0;
  end else begin
    // busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda
    hay <= 0;
    for (int k = N-1; k >= 0; k--) begin
      reg [2*N-1:0] j;
      j[2*N-1:2*N-N] <= {ptr, k};
      if (j[2*N-1:2*N-N] >= N) begin
        j[2*N-1:2*N-N] <= j[2*N-1:2*N-N] - N;  // módulo N sin divisor
      end
      if (req[j[2*N-1:2*N-N]] == 1'b1) begin
        hay <= 1;
      end
    end
    gnt <= {N{1'b0}};
  end

  if (~rst && hay) begin
    gnt[ptr] <= 1'b1;
    ptr <= (ptr == N - 1 ? 0 : ptr + 1);
  end
end

endmodule
