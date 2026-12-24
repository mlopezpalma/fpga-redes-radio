module sigma_delta #(parameter W = 16, ORDEN = 2, G = 5) (
    input clk,
    input rst,
    input [W-1:0] x,
    output reg signed [(W+G-1):0] w1,
    output reg signed [(W+G-1):0] w2,
    output y
);

    // Integradores con signo de W+G bits, a cero con rst síncrono
    always @(posedge clk) begin
        if (rst) begin
            w1 <= 0;
            w2 <= 0;
        end else begin
            // w1 <= w1 + x - v; si ORDEN=2, w2 <= w2 + w1 - 2v (w1 viejo)
            if (ORDEN == 2) begin
                w1 <= w1 + x - ((signed [(W+G-1):0])1'b1 << (W-1));
                w2 <= w2 + w1 - 2*((signed [(W+G-1):0])1'b1 << (W-1));
            end else begin
                w1 <= w1 + x - ((signed [(W+G-1):0])1'b1 << (W-1));
            end
        end
    end

    // s = bit de signo de w2 (o de w1 si ORDEN=1); y = ~s, combinacional
    assign s = ORDEN == 2 ? w2[W-1] : w1[W-1];
    assign y = ~s;

    // v = s ? -2^(W-1) : 2^(W-1)
    assign v = (ORDEN == 2 ? w2[W-1] : w1[W-1]) ? -(1 << (W-1)) : (1 << (W-1));

endmodule
