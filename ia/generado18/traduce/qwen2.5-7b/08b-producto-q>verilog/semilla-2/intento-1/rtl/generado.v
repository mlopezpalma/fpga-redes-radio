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
  typedef time_resolved_sfixed#(.TW(2*L + 1), .TF(-2*F)) p_t;
  typedef time_resolved_sfixed#(.TW(W-1), .TF(F)) y_t;

  reg [W-1:0] p [0:3]; // Utilizamos un array para simular la etapa de redondeo

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      p[0] <= 0;
      p[1] <= 0;
      p[2] <= 0;
      p[3] <= 0;
      y <= 0;
    end else begin
      // etapa 1: producto exacto (un DSP)
      p[0] <= {a, 1'b0} * {b, 1'b0};
      p[1] <= p[0];
      p[2] <= p[1];
      p[3] <= p[2];

      // etapa 2: vuelta al formato de salida
      y <= $signed($resize(p[3], W));
    end
  end
endmodule
