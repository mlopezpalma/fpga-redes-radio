module arbitro (
  input clk,
  input rst,                  // síncrono, activo alto
  input [N-1:0] req,
  output reg [N-1:0] gnt
);

parameter N = 4;  // valor por defecto

reg [N-1:0] ptr;  // quién tiene la prioridad
reg [N-1:0] idx;
reg hay;

initial begin
  $readmemh("arbitro.hex", req);
end

always @(posedge clk)
begin
  if (rst) begin
    ptr <= 0;
  end else begin
    // busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda
    idx <= 0;
    hay <= 0;
    for (int k = N-1; k >= 0; k--) begin
      j[N-1:0] <= {ptr, k};
      if (j[2*N-1:2*N-N]) >= N begin
        j[2*N-1:2*N-N] <= j[2*N-1:2*N-N] - N;  // módulo N sin divisor
      end
      if (req[j[2*N-1:2*N-N]] == 1'b1) begin
        idx[N-1:0] <= j[2*N-1:2*N-N];
        hay <= 1;
      end
    end
    gnt <= {N{1'b0}};
    if (hay) begin
      gnt[idx[N-1:0]] <= 1'b1;
      ptr <= (idx == N - 1 ? 0 : idx + 1);
    end
  end
end

always @(posedge clk)
begin
  // sincronización con el proceso anterior para evitar problemas de orden de evaluación
  if (~rst) begin
    ptr <= 0;
  end else begin
    if (hay) begin
      gnt[idx[N-1:0]] <= 1'b1;
      ptr <= (idx == N - 1 ? 0 : idx + 1);
    end
  end
end

endmodule
