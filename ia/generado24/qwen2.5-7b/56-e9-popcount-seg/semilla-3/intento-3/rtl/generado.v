module popcount_seg #(parameter N=64, parameter W=$clog2(N)+1) (input clk, input rst, input [N-1:0] x, output reg [W-1:0] c);
    reg [W-1:0] stage1_out [3:0];
    reg [W-1:0] stage2_out;

    // Function to calculate the popcount
    function integer popcount;
        input [N-1:0] x;
        integer i, count = 0;
        for (i = 0; i < N; i = i + 1) begin
            if (x[i]) count = count + 1;
        end
        popcount = count;
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Initialize stage1_out and stage2_out to zero
            for (integer i = 0; i < 4; i = i + 1) begin
                stage1_out[i] <= 0;
            end
            stage2_out <= 0;
        end else begin
            // Stage 1: Calculate popcount for N/4 bits and register the result
            for (integer i = 0; i < 4; i = i + 1) begin
                integer idx = i * (N / 4);
                stage1_out[i] <= popcount(x[idx +: N/4]);
            end
            
            // Stage 2: Sum the results from stage 1 and register the result
            stage2_out <= stage1_out[0] + stage1_out[1] + stage1_out[2] + stage1_out[3];
        end
        
        c <= stage2_out;
    end
endmodule
