module producto_q #(
  parameter W = 16,   // bits de a, b e y (con signo)
  parameter F = 15    // bits fraccionarios
) (
  input wire clk,
  input wire rst,
  input wire [W-1:0] a,
  input wire [W-1:0] b,
  output reg [W-1:0] y
);
  localparam L = W - F - 1;          // índice del bit de signo
  typedef signed #(L+2*F+1) p_t;    // formato de a, b e y
  reg [2*L + 1: -2*F] p;             // producto exacto

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      p <= 0;
      y <= 0;
    end else begin
      // etapa 1: producto exacto (un DSP)
      p <= {a[W-1], a[0:W-F-1]} * {b[W-1], b[0:W-F-1]};
      // etapa 2: vuelta al formato de salida
      y <= resize(p, W);
    end
  end
endmodule
