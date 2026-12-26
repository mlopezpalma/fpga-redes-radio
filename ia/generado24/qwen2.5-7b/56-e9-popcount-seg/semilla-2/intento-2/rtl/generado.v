module popcount_seg #(parameter N=64, parameter W=7) (input clk, input rst, input [N-1:0] x, output reg [W-1:0] c);
  reg [W/2-1:0] stage1_out [3:0];
  reg [W-1:0] stage2_out;

  always @(posedge clk) begin
    if (rst) begin
      for (integer i = 0; i < 4; i = i + 1) begin
        stage1_out[i] <= 0;
      end
      stage2_out <= 0;
    end else begin
      // Stage 1: Calculate popcount of N/4 bits and register the result
      for (integer i = 0; i < 4; i = i + 1) begin
        reg temp_sum [W-1:0];
        integer base_index = i * (N/4);
        for (integer j = 0; j < N/4; j = j + 1) begin
          temp_sum[j/W] <= temp_sum[j/W] + (x[base_index+j] == 1)? 1 : 0;
        end
        stage1_out[i] <= temp_sum[W-1];
      end

      // Stage 2: Sum the results of stage 1 and register the result
      reg [W-1:0] sum;
      for (integer i = 0; i < W/2; i = i + 1) begin
        sum[i] <= 0;
        for (integer j = 0; j < 4; j = j + 1) begin
          sum[i] <= sum[i] + stage1_out[j][i];
        end
      end
      stage2_out <= sum;
    end
  end

  // Assign the final result to the output register
  always @(posedge clk) begin
    c <= stage2_out;
  end
endmodule
