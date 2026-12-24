// Sigma-delta de orden 1 con dither dentro del lazo (ejercicio 10 del
// capítulo 25): el cuantificador mira w1 + d, con d uniforme de DB bits
// sacado de un LFSR. El dither queda conformado por (1 - z^-1).
module sd_dither #(
  parameter W  = 16,
  parameter G  = 5,
  parameter DB = 17   // d en [-2^(DB-1), 2^(DB-1)): un escalón 2·FS
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] x,
  output wire                y
);
  localparam B = W + G;
  reg signed [B-1:0] w1 = 0;
  reg [31:0]         lfsr = 32'd1;
  wire signed [B-1:0] d = $signed({{(B-DB){1'b0}}, lfsr[DB-1:0]})
                          - (1 <<< (DB-1));
  wire signed [B-1:0] q = w1 + d;
  wire               s = q[B-1];
  assign y = ~s;
  wire signed [B-1:0] v  = s ? -(1 <<< (W-1)) : (1 <<< (W-1));
  wire signed [B-1:0] xe = {{G{x[W-1]}}, x};

  always @(posedge clk) begin
    if (rst) begin
      w1   <= 0;
      lfsr <= 32'd1;
    end else begin
      w1   <= w1 + xe - v;
      lfsr <= (lfsr >> 1) ^ (lfsr[0] ? 32'h80200003 : 32'd0);
    end
  end
endmodule
