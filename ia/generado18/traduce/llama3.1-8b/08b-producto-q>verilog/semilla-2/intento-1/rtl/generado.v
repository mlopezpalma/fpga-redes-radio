module producto_q (
  input clk,
  input rst,
  input signed [W-1:0] a,
  input signed [W-1:0] b,
  output signed [W-1:0] y);

parameter W = 16;   // bits de a, b e y (con signo)
parameter F = 15;   // bits fraccionarios

reg signed [2*L + 1: -2*F] p;

initial begin
    $readmemh("datos.hex", datos);
end

always @(posedge clk) begin
    if (rst == 1) begin
        p <= {W{1'b0}};
        y <= {W{1'b0}};
    end else begin
        // etapa 1: producto exacto (un DSP)
        p <= to_sfixed(a, W + F + 1, -F) * to_sfixed(b, W + F + 1, -F);
        // etapa 2: vuelta al formato de salida
        y <= signed(resize(p, W + F + 1, -F,
                          fixed_saturate, fixed_round));
    end
end

endmodule
