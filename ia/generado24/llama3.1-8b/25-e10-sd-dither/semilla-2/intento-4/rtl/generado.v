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
    reg [W+G-1:0] d;
    begin
      d = {{(DB{1'b0}), lfsr[DB-1+:DB]}, {1'b0}};
    end

    // Integrador de primer orden
    reg [W-1:0] w1_int;

    // Actualización del integrador y generación de salida
    begin
      w1 = (w1 + int'(x)) % ((1 << (W+G)) - 1);
      if (w1[W-1] == 0) begin
        y <= 'b00;
      end else begin
        y <= 'b01;
      end

      // Dither
      w1 = w1 + d;
    end
  end
end

function [G:0] envolve(input [G:0] v);
  localparam m = 1 << G;
  return ((v + (m >> 1)) % m) - (m >> 1);
endfunction

endmodule
