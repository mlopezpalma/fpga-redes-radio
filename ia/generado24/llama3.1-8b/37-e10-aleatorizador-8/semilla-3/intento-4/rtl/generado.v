module aleatorizador8(
  input clk,
  input rst_n, // sincrono, alto; registro a 7'h7F
  input carga,
  input [6:0] semilla,
  input autosinc,
  input deshacer,
  output reg x_val,
  output wire [7:0] x,
  output wire [7:0] y,
  output reg y_val
);

reg [7:0] r;
reg bit t;

always @(posedge clk or posedge rst_n)
  if (!rst_n)
    begin
      r <= 7'h7F;
      x_val <= 0;
      y_val <= 0;
    end
  else
    begin
      {r[7:1], t} = {{(r >> 3) ^ (r >> 6)} & 1, r << 1};
      if (carga)
        x <= {t, r[7:1]};
      else
        x <= {1'b0, r[7:1]};

      y <= {t, r[7:1]};
      y_val <= (x_val && !carga) || y_val;
    end

endmodule
