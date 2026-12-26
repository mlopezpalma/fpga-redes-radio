module media_exp_k #(parameter W=16, parameter G=8, parameter KB=3) (
    input wire clk,
    input wire rst,
    input wire x_val,
    input wire [W-1:0] x,
    input wire [KB-1:0] k,
    output reg y_val,
    output reg signed [W+G:0] y
);

reg signed [W+G+1:0] acc;
integer alpha;

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        y_val <= 0;
        y <= 0;
    end else begin
        if (x_val) begin
            // Calculate the scaling factor based on k
            alpha = 2 ** k;

            // Update accumulator with exponential smoothing formula
            acc <= acc + ((x << G) - acc) >> k;
        end

        // Redondeo al más cercano
        y <= {acc[W+G:W], 1'b0} + (acc[W+G] ? 1 : 0);

        // Set the valid output signal after a delay of 2 clock cycles
        if (y_val) begin
            y_val <= 0;
            #1;  // Delay for one cycle
            y_val <= 1;
        end else begin
            y_val <= 0;
        end
    end
end

always @(posedge clk) begin
    if (!rst && !y_val) begin
        acc <= 0;
    end
end

endmodule
