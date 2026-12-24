module sigma_delta #(parameter W = 16, ORDEN = 2, G = 5) (
    input clk,
    input rst,
    input [W-1:0] x,
    output reg signed [(W+G-1):0] w1,
    output reg signed [(W+G-1):0] w2,
    output reg y
);

reg signed [(W+G-1):0] v;
reg s;

always @(posedge clk) begin
    if (rst) begin
        w1 <= 0;
        w2 <= 0;
        s <= 0;
        y <= 0;
        v <= 0;
    end else begin
        if (ORDEN == 2) begin
            w1 <= w1 + x - v;
            w2 <= w2 + w1 - 2 * v;
        end else begin
            w1 <= w1 + x - v;
        end
        s <= ORDEN == 2 ? w2 >= 0 : w1 >= 0;
        y <= ~s;
        if (s >= 0) begin
            v <= (1 << (W-1)) - 1;
        end else begin
            v <= -(1 << (W-1));
        end
    end
end

always_comb begin
    if (ORDEN == 2) begin
        w2 <= w2 + w1 - 2 * v;
    end
end

endmodule
