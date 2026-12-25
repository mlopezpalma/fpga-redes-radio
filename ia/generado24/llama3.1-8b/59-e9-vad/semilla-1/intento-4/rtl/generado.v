module vad(
  input clk,
  input rst,
  input val,
  input [3:0] b[15:0],
  input [7:0] l[15:0],
  output reg val_sal,
  output reg voz,
  output wire [11:0] s
);

parameter UMBRAL = 550;
parameter H = 4;

reg [3:0] cnt;

wire temp_voz, temp_s;

always @(posedge clk) begin
  if (rst) begin
    val_sal <= 1'b0;
    voz <= 1'b0;
    cnt <= 4'h0;
  end else begin
    if (val) begin
      s <= {l[15], l[14], l[13], l[12],
            l[11], l[10], l[9], l[8],
            l[7], l[6], l[5], l[4],
            l[3], l[2], l[1], l[0]};
      voz <= 1'b1;
      cnt <= H;
    end else begin
      s <= {s[11:8], s[7:4], s[3:0]};
      voz <= voz & (cnt != 1);
      cnt <= cnt - 1;
    end
    if (cnt == 1) val_sal <= voz;
  end
end

always @(posedge clk) begin
  if (rst) voz <= 1'b0;
end

reg [11:0] temp_sum;

always @(posedge clk) begin
  if (val) temp_sum <= {l[15], l[14], l[13], l[12],
                        l[11], l[10], l[9], l[8],
                        l[7], l[6], l[5], l[4]};
end

assign voz = voz | ((temp_sum > UMBRAL) && (!val));

endmodule
