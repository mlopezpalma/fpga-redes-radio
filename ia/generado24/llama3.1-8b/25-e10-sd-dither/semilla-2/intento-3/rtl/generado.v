module sd_dither #(parameter W=16, G=5, DB=17) (
  input clk,
  input rst,
  input signed [W-1:0] x,
  output reg signed [1:0] y
);

reg [31:0] lfsr;
reg [W+G-1:0] w1;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    lfsr <= 'h7FFFFFFF;
    w1 <= 'h0;
    y <= 'b00;
  end else begin
    // LFSR de 32 bits
    lfsr[31] = ^(lfsr[30], lfsr[31]);
    lfsr[30:1] = lfsr[29:0];

    // Generador de dither
    reg [W+G-1:0] d = {{(DB{1'b0}), lfsr[DB-1+:DB]}, {1'b0}};
    reg [W+G-1:0] envuelve_w1;
    begin
      envuelve_w1 = (w1 + int'(x)) % ((1 << (W+G)) - 1);
      envuelve_w1 = envolve(envuelve_w1, W+G);
    end

    // Integrador de primer orden
    reg [W-1:0] w1_int;
    begin
      w1_int[W-1:] = {w1[W-1:], ~envuelve_w1[W-1+:W]};
      y <= (w1_int[W-1] == 0) ? 'b00 : 'b01;
    end

    // Actualización del integrador
    w1 <= envolve(envuelve_w1, W+G);
  end
end

function [G:0] envolve(input [G:0] v);
  localparam m = 1 << G;
  return ((v + (m >> 1)) % m) - (m >> 1);
endfunction

endmodule
