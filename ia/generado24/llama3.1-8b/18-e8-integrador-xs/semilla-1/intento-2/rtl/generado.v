module integrador_xs(
    input  clk,
    input  rst,
    input  signed [W-1:0] x,
    input  x_val,
    input  resta,
    output signed [A-1:0] y,
    output sat
);

reg signed [W+1:0] xs; // señal xs de W+1 bits para la negación del lazo del acumulador
reg signed [W-1:0] v1;
reg signed [A-1:0] s;

always @(posedge clk)
begin
    if (rst)
        begin
            y <= 0;
            sat <= 0;
            xs <= 0;
            v1 <= 0;
        end
    else
        begin
            if (v1)
                begin
                    s = y + xs;
                    y <= min(max(s, -LIM), LIM);
                    sat <= int'(abs(s) > LIM);
                end
            v1 <= x_val;
            xs <= (-x) ? -(xs[W+1:0] + 1) : (xs[W+1:0] + 1); // negación del lazo del acumulador
        end
end

assign sat = int'(abs(y) > LIM);

endmodule
