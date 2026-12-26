module fm_producto #(parameter W=16) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] i_ent,
    input wire [W-1:0] q_ent,
    output reg [W+1:0] val_sal,
    output reg [W+1:0] frec
);

reg [W-1:0] i_reg, q_reg;
always @(posedge clk or posedge rst) begin
    if (rst)
        i_reg <= 0;
    else if (val_ent)
        i_reg <= i_ent;
end

always @(posedge clk or posedge rst) begin
    if (rst)
        q_reg <= 0;
    else if (val_ent)
        q_reg <= q_ent;
end

reg [2*W-1:0] prod1, prod2;

// Multiplicadores
assign prod1 = {i_reg[0], i_reg} * q_ent; // Concatenación y multiplicación
assign prod2 = {q_reg[0], q_reg} * i_ent; // Concatenación y multiplicación

wire signed [2*W-1:0] result = prod1 - prod2;

always @(posedge clk or posedge rst) begin
    if (rst)
        val_sal <= 0;
    else if (val_ent)
        val_sal <= result >> W;
end

assign frec = val_sal;

endmodule
