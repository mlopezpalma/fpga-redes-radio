module integrador_xs #(parameter W=16, parameter A=20) (
    input wire clk,
    input wire rst,
    input signed [W-1:0] x,
    input wire x_val,
    input wire resta,
    output reg signed [A-1:0] y,
    output reg sat
);

reg signed [W+1:0] xs;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y <= 0;
        sat <= 0;
    end else if (x_val) begin
        xs <= {xs[W], x};
    end else if (!x_val && !sat) begin
        if (resta)
            xs <= xs >> 1;
        else
            xs <= xs << 1;
    end

    if (x_val) begin
        reg signed [A-1:0] sum;
        sum = y + xs[W+1:2];
        y <= sum[A-1:0];
        sat <= (sum >= (1 << (A-1))) || (sum < -(1 << (A-1)));
    end
end

endmodule
