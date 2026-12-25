module popcount_seg #(
    parameter N=64, 
    parameter W=$clog2(N)
) (
    input wire clk,
    input wire [N-1:0] x,
    output reg [W-1:0] c
);

reg [W-1:0] stage1_out [3:0];
reg [W-1:0] stage2_out;

always @(posedge clk) begin
    // Stage 1: Calculate popcount for N/4 bits and register the results.
    if (x[63:56]) begin
        stage1_out[0] <= x[63:56];
        stage1_out[1] <= x[55:48];
        stage1_out[2] <= x[47:40];
        stage1_out[3] <= x[39:32];
    end else if (x[55:48]) begin
        stage1_out[0] <= 0;
        stage1_out[1] <= x[55:48];
        stage1_out[2] <= x[47:40];
        stage1_out[3] <= x[39:32];
    end else if (x[47:40]) begin
        stage1_out[0] <= 0;
        stage1_out[1] <= 0;
        stage1_out[2] <= x[47:40];
        stage1_out[3] <= x[39:32];
    end else if (x[39:32]) begin
        stage1_out[0] <= 0;
        stage1_out[1] <= 0;
        stage1_out[2] <= 0;
        stage1_out[3] <= x[39:32];
    end

    // Stage 2: Sum the results from stage 1 and register the sum.
    if (x[63:56]) begin
        stage2_out <= stage1_out[0] + stage1_out[1] + stage1_out[2] + stage1_out[3];
    end else if (x[55:48]) begin
        stage2_out <= stage1_out[1] + stage1_out[2] + stage1_out[3];
    end else if (x[47:40]) begin
        stage2_out <= stage1_out[2] + stage1_out[3];
    end else if (x[39:32]) begin
        stage2_out <= stage1_out[3];
    end
    
    // Output the result from stage 2.
    c <= stage2_out;
end

endmodule
