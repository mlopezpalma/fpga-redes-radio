module media_exp_carga #(
    parameter W = 16,
    parameter K = 4,
    parameter G = 4
)(clk, rst, x_val, x, carga, acc, y_val, y);
    input clk, rst;
    input x_val;
    input [W-1:0] x;
    input carga;
    output reg [W-1:0] acc;
    output reg y_val;
    output reg [W-1:0] y;

    always @(posedge clk) begin
        if (rst) begin
            acc <= 0;
            y_val <= 0;
            y <= 0;
        end else if (x_val && carga) begin
            // Load the initial value when loading
            acc <= x << G;
            y_val <= 1;
            y <= acc + (1 << (G - 1));
            y <= y >> G;
        end else if (x_val) begin
            // Update accumulator with exponential moving average
            acc <= acc + (((x << G) - acc) >> K);
            y_val <= 1;
            y <= acc + (1 << (G - 1));
            y <= y >> G;
        end else begin
            y_val <= 0; // No new value, keep previous state
            y <= 0;     // Reset output to 0 if no new value
        end
    end
endmodule
