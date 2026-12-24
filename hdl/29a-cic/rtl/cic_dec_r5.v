// El CIC de 29a con R = 5, N = 3, M = 2 y 12 → 14 bits, para su segundo banco.
module cic_dec_r5 (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [11:0] x,
    input  wire               x_val,
    output wire signed [13:0] y,
    output wire               y_val
);
    cic_dec #(.R(5), .N(3), .M(2), .WIN(12), .WOUT(14)) u (
        .clk(clk), .rst(rst), .x(x), .x_val(x_val), .y(y), .y_val(y_val));
endmodule
