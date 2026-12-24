module media_exp #(
    parameter W = 16,
    parameter K = 4,
    parameter G = 4
) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] x,
    input wire x_val,
    output reg [W-1:0] y,
    output reg y_val
);

reg [W+G-1:0] acc;
reg v1;

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        v1 <= 0;
        y_val <= 0;
    end else begin
        if (x_val) begin
            reg [W+G-1:0] dif;
            reg [W+G-1:0] red;

            dif = {W+G{signed'(x)}[W-1]} - acc;
            red = acc + {{G{1'b0}, 2**(G-1)}};

            acc <= acc + (dif >> K);
        end
        v1 <= x_val;
        y_val <= v1;
    end

    y <= (red >> G)[W-1:0];
end

endmodule
