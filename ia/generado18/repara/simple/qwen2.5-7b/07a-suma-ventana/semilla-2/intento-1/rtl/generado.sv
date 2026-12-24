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

  // Sumador árbol binario
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      sal_val <= 0;
      y <= 0;
      for (int i = 0; i < N; i = i + 1) begin
        buffer[i] <= 0;
      end
    end else if (ent_val && ~sal_val) begin
      sal_val <= 1;
      for (int i = 0; i < N-1; i = i + 1) begin
        buffer[i] <= buffer[i+1];
      end
      buffer[N-1] <= x;
    end else if (~ent_val && sal_val) begin
      sal_val <= 0;
      y <= 0;
      for (int i = N-2; i >= 0; i = i - 1) begin
        buffer[i+1] <= buffer[i];
      end
    end
  end

  // Cálculo de la suma
  always_comb begin : sum_calculation
    if (~sal_val && ent_val) begin
      y = 0;
      for (int i = 0; i < N; i = i + 1) begin
        y += buffer[i];
      end
    end else if (sal_val) begin
      // No se actualiza la suma en este ciclo
    end else if (~ent_val && ~sal_val) begin
      // Mantener la suma inalterada durante el tiempo de latencia
    end
  end

endmodule
