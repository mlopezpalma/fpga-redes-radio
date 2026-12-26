module media_exp_carga(
  input  clk,
  input  rst,
  input  [W-1:0] x,
  input  x_val,
  input  carga,
  output reg signed [G-1:0] y,
  output wire [1:0] y_val
);

parameter W = 16, K = 4, G = 4;

reg [W-1:0] acc;
reg v1, v2;

always @(posedge clk)
begin
  if (rst == 1'b0)
    acc <= 0;
  else begin
    y <= ((acc + (1 << (G - 1))) >> G);
    if (x_val) begin
      if (carga) begin
        acc <= x << G;
      end else begin
        acc <= acc + (((x << G) - acc) >> K);
      end
    end
    v2 <= (x_val == 1'b1)? 2'b10 : 2'b00;
  end
end

assign y_val = v2;

initial begin
  $dumpfile("media_exp_carga.vcd");
  $dumpvars(0, media_exp_carga);
end

endmodule
