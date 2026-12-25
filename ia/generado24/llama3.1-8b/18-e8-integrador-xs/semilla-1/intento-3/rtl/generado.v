module integrador_xs(
    input  clk,
    input  rst,
    input  signed [W-1:0] x,
    input  x_val,
    input  resta,
    output signed [A-1:0] y,
    output sat
);

parameter W = 16;
parameter A = 20;

reg signed [W+1:0] xs; // señal xs de W+1 bits para la negación del lazo del acumulador
reg signed [W-1:0] v1;
reg signed [A-1:0] y_reg; // registro para el valor actual de y
reg sat_reg;

always @(posedge clk)
begin
    if (rst)
        begin
            xs <= 0;
            v1 <= 0;
            y_reg <= 0;
            sat_reg <= 0;
        end
    else
        begin
            if (v1)
                begin
                    s = y_reg + xs[W+1:0];
                    y_reg <= min(max(s, -LIM), LIM);
                    sat_reg <= int'(abs(s) > LIM);
                end
            v1 <= x_val;
            xs <= (-x) ? -(xs[W+1:0] + 1) : (xs[W+1:0] + 1); // negación del lazo del acumulador
        end
end

assign sat = sat_reg;

endmodule
