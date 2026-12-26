module media_exp_carga #(parameter W=16, parameter K=4, parameter G=4) (
    input wire clk,
    input wire rst,
    input wire x_val,
    input wire [W-1:0] x,
    input wire carga,
    output reg y,
    output reg y_val
);

reg [W+G-1:0] acc;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= 0;
        y <= 0;
        y_val <= 0;
    end else if (x_val && carga) begin
        // Set acc to x << G when loading with carga
        acc <= x << G;
        // Simulate to_signed for Python compatibility using bit slicing
        y <= {acc[W+G-1:W], 1'b0} >> G;
        y_val <= 1;
    end else if (x_val) begin
        // Update acc with the exponential moving average formula
        acc <= acc + (((x << G) - acc) >> K);
        // Simulate to_signed for Python compatibility using bit slicing
        y <= {acc[W+G-1:W], 1'b0} >> G;
        y_val <= 1;
    end else begin
        y <= y;
        y_val <= 0;
    end
end

endmodule
