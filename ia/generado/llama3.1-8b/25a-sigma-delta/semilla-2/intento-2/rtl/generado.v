module sigma_delta #(parameter W = 16, ORDEN = 2, G = 5) (
    input clk,
    input rst,
    input [W-1:0] x,
    output reg [(W+G-1):0] w1,
    output reg [(W+G-1):0] w2,
    output y
);

reg signed [(W-1):0] s, v;

always @(posedge clk) begin
    if (rst) begin
        w1 <= 0;
        w2 <= 0;
    end else begin
        // w1 <= w1 + x - v; si ORDEN=2, w2 <= w2 + w1 - 2v (w1 viejo)
        if (ORDEN == 2) begin
            w1 <= w1 + x - ((1 << (W-1)));
            w2 <= w2 + w1 - 2*((1 << (W-1)));
        end else begin
            w1 <= w1 + x - ((1 << (W-1)));
        end
    end

endmodule
