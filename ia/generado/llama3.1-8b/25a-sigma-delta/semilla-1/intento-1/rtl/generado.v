module sigma_delta #(parameter W = 16, parameter ORDEN = 2, parameter G = 5) (
    input rst,
    input signed [W+G-1:0] w1_i,
    input signed [W+G-1:0] w2_i,
    input signed [W-1:0] x,
    output reg signed [W-1:0] y
);

reg signed [W+G-1:0] w1, w2;

always @(posedge rst or posedge clk) begin
    if (rst) begin
        w1 <= 0;
        w2 <= 0;
    end else begin
        w1 <= w1 + x - v;
        if (ORDEN == 2) begin
            w2 <= w2 + w1 - 2 * v;
        end
    end
end

reg signed [W-1:0] s, v;

always_comb begin
    s = (ORDEN == 2) ? w2 : w1;
    y = (~s) ? 1'b1 : 1'b0;
    v = (s >= 0) ? (1 << (W - 1)) : -(1 << (W - 1));
end

endmodule
