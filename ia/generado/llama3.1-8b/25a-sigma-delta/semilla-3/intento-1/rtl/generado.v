module sigma_delta #(parameter W = 16, ORDEN = 2, G = 5) (
    input clk,
    input rst,
    input [W-1:0] x,
    output reg signed [(W+G-1):0] w1,
    output reg signed [(W+G-1):0] w2,
    output y
);

reg signed [(W+G-1):0] v;

always @(posedge clk) begin
    if (rst) begin
        w1 <= 0;
        w2 <= 0;
    end else begin
        s = w2 ? 1 : (ORDEN == 1 ? 1 : 0);
        y <= ~s;
        v <= (s == 1) ? ((1 << (W-1)) - 1) : -(1 << (W-1));
        if (ORDEN == 2) begin
            w1 <= w1 + x - v;
            w2 <= w2 + w1 - 2 * v;
        end else begin
            w1 <= w1 + x - v;
        end
    end
end

always_comb begin
    v = (s == 1) ? ((1 << (W-1)) - 1) : -(1 << (W-1));
end

endmodule
