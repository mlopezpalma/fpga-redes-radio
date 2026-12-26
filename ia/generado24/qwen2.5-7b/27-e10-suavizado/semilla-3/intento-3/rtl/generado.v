module suavizado #(parameter W=16, parameter K=4) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    output reg [W-1:0] y,
    output reg val_sal
);

reg [W+K-1:0] s;

always @(posedge clk or posedge rst) begin
    if (rst)
        s <= 0;
    else if (val_ent)
        s <= s + x - (s >> K);
end

assign y = (s + (1 << (K - 1))) >> K;
assign val_sal = val_ent;

endmodule
