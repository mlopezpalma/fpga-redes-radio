module neurona_gamma #(parameter N=16, BT=10) (
    input clk,
    input rst,
    input ent_val,
    input pri,
    input ult,
    input [N-1:0] x,
    input [N-1:0] w,
    input [BT-1:0] umbral,
    input neg,

    output reg val_sal,
    output reg h,
    output reg [BT-1:0] cuenta
);

reg [N-1:0] pc;

always @(posedge clk or posedge rst) begin
    if (rst)
        pc <= 0;
    else if (ent_val) begin
        pc <= pc + popcount(x ^ w);
    end
end

wire [BT-1:0] umbral_neg = umbral when (~neg) else ~umbral;

assign h = (ult & (~neg & (cuenta >= umbral))) | (ult & (neg & (cuenta <= umbral)));

always @(posedge clk or posedge rst) begin
    if (rst)
        cuenta <= 0;
    else if (pri)
        cuenta <= 0;
    else if (ent_val)
        cuenta <= cuenta + pc;
end

assign val_sal = (h & ~neg);

function [N-1:0] popcount(input [N-1:0] x);
  reg i, count;
  count = 0;
  for (i=0; i<N; i=i+1)
    if (~x[i])
      begin
        count <= count + 1;
      end
  return count;
endfunction

reg [BT-1:0] umbral_int;

initial begin
  umbral_int = {umbral, 1'b1};
end

endmodule
