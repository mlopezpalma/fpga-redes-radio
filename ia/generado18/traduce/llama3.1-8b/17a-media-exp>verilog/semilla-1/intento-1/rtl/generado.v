module media_exp (
    input clk,
    input rst,
    input signed [W - 1:0] x,
    input x_val,
    output signed [W - 1:0] y,
    output y_val
);
    parameter W = 16;
    parameter K = 4;
    parameter G = 4;

    reg signed [W + G - 1:0] acc;   // y·2^G
    reg v1;

    always @(posedge clk)
        if (rst) begin
            acc <= '0;
            v1 <= '0;
            y_val <= '0;
        end else begin
            signed [W + G + 1:0] dif;
            signed [W + G - 1:0] red;

            dif = {W + G, x} << G - 1 - W - G - 1 - 1 - K - 1 - 1 - 1;
            red = acc + {{W + G - 1, {G{1'b0}}}, 2 ** (G - 1)};
            if (x_val) begin
                acc <= acc + resize(shift_right(dif, K), W + G);
            end
            v1 <= x_val;
            y_val <= v1;
            y <= {{W - 1{1'b0}}, red >> G};
        end
endmodule
