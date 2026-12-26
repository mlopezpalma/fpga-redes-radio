module fir_ts(
    input clk,
    input rst,
    input [WX-1:0] x,
    input x_val,
    output reg [WO-1:0] y,
    output y_val,
    output reg [LATENCIA-1:0] valid
);

parameter N = 31;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 35;
parameter WO = 16;
parameter SIMETRICO = -1;
parameter COEF = "fir_coef.hex";

reg [WA-1:0] coef;
reg [FRAC-1:0] acc;

always @(posedge clk)
begin
    if (rst)
        valid <= 0;
    else
        valid <= valid + 1;
end

always @(posedge clk)
begin
    if (x_val)
    begin
        coef <= COEF[coef+1];
        acc <= {acc[FRAC-2:0], SIMETRICO * coef[WC-1]};
    end
end

always @(posedge clk)
begin
    if (valid == LATENCIA)
    begin
        y <= (acc >> FRAC) + (coef << (WO - 1));
        valid <= 0;
    end
end

assign y_val = (valid == LATENCIA);
