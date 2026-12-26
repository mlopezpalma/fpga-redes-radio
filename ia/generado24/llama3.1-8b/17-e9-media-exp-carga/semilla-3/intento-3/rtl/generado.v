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

reg [W-1:0] carga_reg;

always @(posedge clk)
begin
    if (carga)
        carga_reg <= x;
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

reg y_val;

always @(posedge clk)
begin
    if (rst)
        y_val <= 0;
    else if (x_val && carga)
        y_val <= 1;
    else
        y_val <= (acc_reg == acc) ? 1 : 0;
end

endmodule
