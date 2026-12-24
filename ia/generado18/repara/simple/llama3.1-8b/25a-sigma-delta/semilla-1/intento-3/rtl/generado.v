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
    end else begin
        s = (ORDEN == 2) ? w2 : w1;
        y <= (~s) ? 1'b1 : 1'b0;

        for (integer i = W-1; i >= 0; i--) begin
            if ((ORDEN == 2) && (i == 0)) begin
                w2[i+G] <= w2[i+G] + w1[i] - 2 * (~s);
            end else begin
                w1[i+G] <= w1[i+G] + x[i] - (~s);
            end

            if ((ORDEN == 2) && (i == 0)) begin
                w2[i] <= w2[i+G];
            end else begin
                w1[i] <= w1[i+G];
            end
        end
    end
end

always_comb begin
    integer i;
    for (i = W-1; i >= 0; i--) begin
        if ((ORDEN == 2) && (i == 0)) begin
            y[i] <= s ? -(1 << (W-1-i)) : (1 << (W-1-i));
        end else begin
            y[i] <= (~w1[i+G]) ? -(1 << (W-1-i)) : (1 << (W-1-i));
        end
    end
end

endmodule
