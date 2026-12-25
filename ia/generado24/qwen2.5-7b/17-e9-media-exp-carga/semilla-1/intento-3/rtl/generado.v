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

    reg [W-1:0] acc_reg;
    reg y_val_reg;
    reg [W-1:0] y_reg;

    always @(posedge clk) begin
        if (rst) begin
            acc <= 0;
            y_val <= 0;
            y <= 0;
        end else if (x_val && carga) begin
            acc <= x << G; // Load the initial value when loading
            y_val <= 1;
            y <= acc + (1 << (G - 1));
            y <= y >> G;
        end else if (x_val) begin
            acc <= acc + (((x << G) - acc) >> K); // Update accumulator with exponential moving average
            y_val <= 1;
            y <= acc + (1 << (G - 1));
            y <= y >> G;
        end else begin
            y_val <= 0; // No new value, keep previous state
            y <= 0;     // Reset output to 0 if no new value
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            acc_reg <= 0;
            y_val_reg <= 0;
            y_reg <= 0;
        end else if (x_val && carga) begin
            acc_reg <= x << G; // Load the initial value when loading
            y_val_reg <= 1;
            y_reg <= acc_reg + (1 << (G - 1));
            y_reg <= y_reg >> G;
        end else if (x_val) begin
            acc_reg <= acc + (((x << G) - acc) >> K); // Update accumulator with exponential moving average
            y_val_reg <= 1;
            y_reg <= acc_reg + (1 << (G - 1));
            y_reg <= y_reg >> G;
        end else begin
            y_val_reg <= y_val; // Keep previous state for y_val
            y_reg <= y;         // Keep previous state for y
        end

        // Register the signals for the next cycle
        acc <= acc_reg;
        y_val <= y_val_reg;
        y <= y_reg;
    end
endmodule
