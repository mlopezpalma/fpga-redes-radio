module fm_producto #(
    parameter W=16
)(
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] i_ent,
    input wire [W-1:0] q_ent,
    output reg [W+15:0] frec,
    output reg [W:0] val_sal
);

reg [2*W-1:0] i_reg;
reg [2*W-1:0] q_reg;

always @(posedge clk or posedge rst) begin
    if (rst)
        {i_reg, q_reg} <= 0;
    else if (val_ent)
        {i_reg, q_reg} <= {i_ent, q_ent};
end

always @(posedge clk) begin
    frec = (i_reg[2*W-1:W] * q_ent - q_reg[2*W-1:W] * i_ent) >> (W-1);
    val_sal = frec;
end

endmodule
