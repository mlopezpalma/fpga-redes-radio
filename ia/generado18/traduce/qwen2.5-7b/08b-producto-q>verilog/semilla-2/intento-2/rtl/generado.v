module producto_q #(
  parameter W = 16,   // bits de a, b e y (con signo)
  parameter F = 15    // bits fraccionarios
) (
  input clk,
  input rst,
  input [W-1:0] a,
  input [W-1:0] b,
  output reg [W-1:0] y
);
  localparam L = W - F - 1;          // índice del bit de signo

  reg [2*L+1:0] p;                   // Producto exacto con un desplazamiento adicional para redondeo

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      p <= 0;
      y <= 0;
    end else begin
      // etapa 1: producto exacto (un DSP)
      p <= {a, 1'b0} * {b, 1'b0};

      // etapa 2: vuelta al formato de salida
      y <= signed(p >> L);
    end
  end
endmodule
