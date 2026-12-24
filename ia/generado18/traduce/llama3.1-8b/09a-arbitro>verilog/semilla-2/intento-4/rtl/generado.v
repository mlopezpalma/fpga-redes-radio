module arbitro (
  input clk,
  input rst,                  // síncrono, activo alto
  input [N-1:0] req,
  output reg [N-1:0] gnt
);

parameter N = 4; // valor por defecto

reg [N-1:0] ptr;
reg [N-1:0] gnt_reg;

integer file_ptr;
reg [31:0] hex_value;
reg [N-1:0] req_internal;
reg done_reading;

initial begin
  file_ptr = $fopen("arbitro.hex", "r");
  if (file_ptr) begin
    for (int i = 0; i < N; i++) begin
      done_reading = 0;
      hex_value = $fscanf(file_ptr, "%x", req_internal[i]);
      done_reading = 1;
    end
    $fclose(file_ptr);
  end else begin
    $error("No se pudo abrir el fichero de configuración.");
  end
end

always @(posedge clk)
  if (rst) begin
    ptr <= 0;
  end else begin
    reg [N-1:0] idx;
    reg hay;
    integer j;
    for (integer k = N-1; k >= 0 && !done_reading; k--) begin
      j = ptr + k;
      if (j >= N) begin
        j = j - N; // módulo N sin divisor
      end
      if (req_internal[j] == 32'h00000001) begin
        idx = j;
        hay = 1;
      end
    end
    gnt <= {N{1'b0}};
    if (hay) begin
      gnt[idx] <= 1'b1;
      if (idx == N-1) begin
        ptr <= 0;
      end else begin
        ptr <= idx + 1;
      end
    end
  end

endmodule
