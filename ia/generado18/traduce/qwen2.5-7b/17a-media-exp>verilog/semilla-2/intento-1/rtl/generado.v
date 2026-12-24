module media_exp #(
    parameter W = 16,
    parameter K = 4,
    parameter G = 4
) (
    input clk,
    input rst,
    input [W-1:0] x,
    input x_val,
    output reg [W-1:0] y,
    output reg y_val
);

reg [W+G-1:0] acc;
wire signed [W+G:0] dif;
wire signed [W+G-1:0] red;

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        v1 <= 0;
        y_val <= 0;
    end else begin
        if (x_val) begin
            dif = {W+G{1'b0}} << G - $signed(x) << 1;
            red = acc + {{G{1'b0}}, (2 ** (G - 1))};
            acc <= acc + (dif >> K);
        end else begin
            acc <= acc;
        end
        v1 <= x_val;
        y_val <= v1;
    end
end

assign y = {W{1'b0}} | ((red >> G)[W-1:0]);

endmodule
