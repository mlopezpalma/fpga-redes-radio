module media_exp_carga(
  input  clk,
  input  rst_n,
  input  [W-1:0] x,
  input  x_val,
  input  carga,
  output reg signed [G-1:0] y,
  output reg [1:0] y_val
);

parameter W = 16, K = 4, G = 4;

reg [W-1:0] acc;
reg v1, v2;

always @(posedge clk)
begin
  if (rst_n == 1'b0)
    acc <= 0;
  else begin
    y <= ((acc + (1 << (G - 1))) >> G);
    y_val <= v1;
    if (x_val) begin
      if (carga) begin
        acc <= x << G;
      end else begin
        acc <= acc + (((x << G) - acc) >> K);
      end
    end
    v2 <= x_val;
  end
end

assign y = ((acc + (1 << (G - 1))) >> G);
assign y_val = v2;

initial begin
  $dumpfile("media_exp_carga.vcd");
  $dumpvars(0, media_exp_carga);
end

endmodule
