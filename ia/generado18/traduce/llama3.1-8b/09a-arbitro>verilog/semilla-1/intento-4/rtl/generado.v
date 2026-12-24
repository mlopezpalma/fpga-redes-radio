module arbitro (
  input clk,
  input rst,                  // síncrono, activo alto
  input [N-1:0] req,
  output reg [N-1:0] gnt
);

parameter N = 4; // valor por defecto

reg [N-1:0] ptr;  // quién tiene la prioridad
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
    hay <= 0;

    for (int k = N-1; k >= 0; k--) begin
      integer j;
      if (ptr + k < N)
        j = ptr + k;
      else
        j = (ptr + k) - N;

      if (req[j] == 1'b1 && !hay) begin
        gnt <= 0;
        hay <= 1;
        ptr <= j;
      end
    end

    if (!hay)
      gnt[0] <= 1;
  end
end

endmodule
