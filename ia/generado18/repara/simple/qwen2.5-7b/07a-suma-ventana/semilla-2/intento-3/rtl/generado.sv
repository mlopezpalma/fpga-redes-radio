module suma_ventana #(
  parameter int W = 12,
  parameter int N = 8,
  parameter int ARQ = 2
) (
  input wire clk,
  input wire rst,
  input wire ent_val,
  input wire [W-1:0] x,
  output reg sal_val,
  output reg signed [W+$clog2(N)-1:0] y
);

  // Buffer para almacenar las muestras
  reg [W-1:0] buffer [N-1:0];

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      sal_val <= 0;
      for (int i = 0; i < N; i = i + 1) begin
        buffer[i] <= 0;
      end
    end else if (ent_val && ~sal_val) begin
      // Actualizar el buffer con la nueva muestra
      sal_val <= 1;
      for (int i = N-2; i >= 0; i = i - 1) begin
        buffer[i+1] <= buffer[i];
      end
      buffer[0] <= x;
    end else if (~sal_val && ent_val) begin
      // Mantener sal_val en 1 durante la latencia y calcular la suma
      sal_val <= 1;
      y <= 0;
      for (int i = 0; i < N; i = i + 1) begin
        y += buffer[i];
      end
    end else if (~sal_val && ~ent_val) begin
      // Mantener sal_val en 0 durante la latencia
      sal_val <= 0;
    end else if (sal_val) begin
      // Mantener sal_val en 1 y calcular la suma
      y <= 0;
      for (int i = 0; i < N; i = i + 1) begin
        y += buffer[i];
      end
    end
  end

endmodule
