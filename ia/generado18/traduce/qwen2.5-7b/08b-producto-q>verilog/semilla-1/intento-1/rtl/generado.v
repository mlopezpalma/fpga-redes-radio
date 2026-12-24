module producto_q #
  ( parameter W = 16, parameter F = 15 )
  (
    input  wire clk,
    input  wire rst,
    input  wire [W-1:0] a,
    input  wire [W-1:0] b,
    output reg  [W-1:0] y
  );
  localparam L = W - F - 1;
  typedef fixed #(L, -F) q_t;
  typedef fixed #(2*L+1, -2*F) p_t;

  reg [2*L+1:0] p;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      p <= 0;
      y <= 0;
    end else begin
      // etapa 1: producto exacto (un DSP)
      p <= $signed(a) * $signed(b);
      // etapa 2: vuelta al formato de salida
      y <= $resize($round($sat(p, q_t'high, q_t'low)), W-1:0);
    end
  end
endmodule

