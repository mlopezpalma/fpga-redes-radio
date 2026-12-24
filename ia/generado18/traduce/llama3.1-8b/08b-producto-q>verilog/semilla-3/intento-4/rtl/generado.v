module producto_q (
  input clk,
  input rst,
  input signed [W-1:0] a,
  input signed [W-1:0] b,
  output reg signed [W-1:0] y);

parameter W = 16;   // bits de a, b e y (con signo)
parameter F = 15;   // bits fraccionarios
localparam L = W - F - 1;

reg [2*L+1:0] p;

initial begin
  $readmemh("producto_q.hex", p);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    p <= '0;
    y <= '0;
  end else begin
    // etapa 1: producto exacto (un DSP)
    {a[W-1:W-F], b[W-1:W-F]} * {b[F+1:W-F], a[F+1:W-F]};
    p <= {{L{1'b0}}, signed({a[W-1:W-F] * b[F+1:W-F][F+1:W-F] + b[W-1:W-F] * a[F+1:W-F][F+1:W-F]}), {F{1'b0}}};
    // etapa 2: vuelta al formato de salida
    y <= signed({W{p[2*L+1]}, p[2*L:0]});
  end
end

endmodule
