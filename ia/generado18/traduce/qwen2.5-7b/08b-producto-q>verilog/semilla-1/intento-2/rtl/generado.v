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
  typedef bit [L+2*F:0] p_t;

  reg [2*L+1:0] p;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      p <= 0;
      y <= 0;
    end else begin
      // etapa 1: producto exacto (un DSP)
      p <= a * b;
      // etapa 2: vuelta al formato de salida
      y <= $signed($resize(p, W-1:0));
    end
  end
endmodule
