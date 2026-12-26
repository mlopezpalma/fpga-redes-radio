module sigmoide(
  input  wire clk,
  input  wire rst,
  input  wire [11:0] val,
  input  wire [11:0] a,

  output reg signed [7:0] y,
  output reg [1:0] val_sal
);

reg signed [15:0] x;
reg signed [3:0] k, f;

reg signed [16:0] c[16];
reg signed [15:0] d[16];

wire signed [7:0] v;

always @(posedge clk)
  if (rst)
    begin
      y <= 0;
      val_sal <= 0;
    end
  else if (val == 1'b1)
    begin
      x <= a / 256.0;
      k <= (a + 2048) >> 8;
      f <= a & 255;

      c[15] <= round(2**16 * sigmoide(k - 8));
      for (int i = 14; i >= 0; i--)
        c[i] <= c[i+1];
      d[15] <= c[16] - c[15];
      for (int i = 15; i > 0; i--)
        d[i] <= d[i+1];

      v <= c[k] + ((d[k] * f) >> 8);
      y <= $min((v + 128) >> 8, 255);
      val_sal <= {2'b00, (v + 128) >> 8};
    end

function signed [16:0] sigmoide(k);
  return round(65536 / (1 + exp(-(k - 8))));
endfunction

reg [15:0] base[16];
reg [15:0] pendiente[16];

initial begin
  $readmemh("base.hex", base);
  $readmemh("pendiente.hex", pendiente);

  for (int i = 0; i < 16; i++)
    c[i] <= base[i];
  for (int i = 0; i < 16; i++)
    d[i] <= pendiente[i];

end

endmodule
