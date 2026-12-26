module media_exp_carga (
    input  wire clk,
    input  wire rst,
    input  wire [W-1:0] x,
    input  wire x_val,
    input  wire carga,
    output reg signed [G-1:0] acc,
    output reg signed [G-1:0] y
);

parameter W = 16;
parameter K = 4;
parameter G = 4;

reg [W-1:0] x_reg;

always @(posedge clk)
begin
    if (rst)
        acc <= 0;
    else if (x_val && carga)
        acc <= x << G;
    else
        acc <= acc + (((x_reg << G) - acc) >> K);
end

assign y = (acc + 1 << (G-1)) >> G;

always @(posedge clk)
begin
    if (rst)
        y <= 0;
    else
        y <= y;
end

reg [W-1:0] x_val_reg;

always @(posedge clk)
begin
    if (x_val)
        x_reg <= x;
    else
        x_reg <= x_reg;
end

reg carga_reg;

always @(posedge clk)
begin
    if (carga)
        carga_reg <= 1;
    else
        carga_reg <= 0;
end

reg [G-1:0] acc_reg;

always @(posedge clk)
begin
    if (rst)
        acc_reg <= 0;
    else
        acc_reg <= ((acc + 2^(G-1)) >> G);
end

always_comb
begin
    y_val = (acc_reg == acc) ? 1 : 0;
end

endmodule
