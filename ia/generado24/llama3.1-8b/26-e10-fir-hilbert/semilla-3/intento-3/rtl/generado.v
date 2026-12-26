module fir_ts(
    input clk,
    input rst,
    input [WX-1:0] x,
    input x_val,
    output reg [WO-1:0] y,
    output reg y_val,
    output reg [4-1:0] valid // Cambiar a un valor constante
);

parameter N = 31;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 35;
parameter WO = 16;
parameter SIMETRICO = -1;
parameter COEF_FILE = "fir_coef.hex";

reg [WA-1:0] coef;
reg [FRAC-1:0] acc;

reg [WC-1:0] coef_shifted;
reg [WO-1:0] y_reg;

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
        coef <= COEF_FILE[coef+1];
        acc <= {acc[FRAC-2:0], SIMETRICO * coef[WC-1]};
        coef_shifted <= {1'b0, coef};
    end
end

always @(posedge clk)
begin
    if (valid == 4) // Cambiar a un valor constante
    begin
        y_reg <= (acc >> FRAC) + (coef_shifted << (WO - 1));
        valid <= 0;
        y_val <= 1;
    end
end

always @(posedge clk)
begin
    if (valid < 4) // Cambiar a un valor constante
    begin
        y <= y_reg;
        y_val <= 0;
    end
end

assign y = y_reg;

endmodule
