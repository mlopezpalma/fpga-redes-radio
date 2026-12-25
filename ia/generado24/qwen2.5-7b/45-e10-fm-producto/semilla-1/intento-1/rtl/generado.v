module fm_producto #(
    parameter W=16
)(
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] i_ent,
    input wire [W-1:0] q_ent,
    output reg [W:0] val_sal,
    output reg [W+15:0] frec
);

reg [2*W-1:0] i_reg;
reg [2*W-1:0] q_reg;

always @(posedge clk or posedge rst) begin
    if (rst)
        i_reg <= 0;
    else if (val_ent)
        i_reg <= {i_reg[W-1:0], i_ent};
end

always @(posedge clk or posedge rst) begin
    if (rst)
        q_reg <= 0;
    else if (val_ent)
        q_reg <= {q_reg[W-1:0], q_ent};
end

always @(posedge clk) begin
    frec = i_reg[2*W-1:W] * q_ent - q_reg[2*W-1:W] * i_ent;
    val_sal = frec >> (W-1);
end

endmodule
