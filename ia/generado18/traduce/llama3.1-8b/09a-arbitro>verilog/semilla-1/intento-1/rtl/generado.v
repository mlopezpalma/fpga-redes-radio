module arbitro (
  input clk,
  input rst,                  // síncrono, activo alto
  input [N-1:0] req,
  output reg [N-1:0] gnt
);

parameter N = 4; // valor por defecto

reg [N-1:0] ptr;  // quién tiene la prioridad
reg [N-1:0] idx;
reg [2*N-2:0] j;
reg hay;

initial begin
  $readmemh("arbitro.hex", req);
end

always @(posedge clk)
begin
  if (rst == 1) begin
    ptr <= 0;
  end else begin
    // busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda
    idx <= 0;
    hay <= 0;
    for (int k = N-1; k >= 0; k--) begin
      j[N-1+k] <= ptr + k;
      if (j[N-1+k] >= N) begin
        j[N-1+k] <= j[N-1+k] - N; // módulo N sin divisor
      end
      if (req[j[N-1+k]] == 1'b1) begin
        idx <= j[N-1+k];
        hay <= 1;
      end
    end
    gnt <= 0;
    if (hay == 1) begin
      gnt[idx] <= 1;
      ptr <= 0 when (idx == N-1) else idx + 1;
    end
  end
end

endmodule
