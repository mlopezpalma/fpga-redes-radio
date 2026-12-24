module sigma_delta #(parameter W = 16, parameter ORDEN = 2, parameter G = 5) (
    input rst,
    input clk,
    input signed [W-1:0] x,
    output reg signed [W-1:0] y
);

reg signed [W+G-1:0] w1, w2;
reg signed [W-1:0] s;

always @(posedge clk) begin
    if (rst) begin
        w1 <= 0;
        w2 <= 0;
        y <= 0;
    end else begin
        s = (ORDEN == 2) ? w2 : w1;
        v = (s >= 0) ? (1 << (W - 1)) : -(1 << (W - 1));
        if (ORDEN == 2) begin
            w2 <= w2 + w1 - 2 * v;
            w1 <= w1 + x - v;
        end else begin
            w1 <= w1 + x - v;
        end
        y <= (~s) ? 1'b1 : 1'b0;
    end
end

reg signed [W-1:0] v;

always_comb begin
    s = (ORDEN == 2) ? w2 : w1;
    v = (s >= 0) ? (1 << (W - 1)) : -(1 << (W - 1));
end

endmodule
