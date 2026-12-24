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

            // Calculate the difference and adjust for signed values
            dif = {W+G{signed'(x)}[W-1]} - acc;
            // Adjust the accumulator with the calculated difference
            acc <= acc + (dif >> K);
        end else begin
            v1 <= 0; // No update if x_val is not asserted
        end

        v1 <= x_val;
        y_val <= v1;

        // Compute the output value by shifting right and truncating to W bits
        y <= (acc >> G)[W-1:0];
    end
end

endmodule
