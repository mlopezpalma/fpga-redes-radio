module ocupacion #(parameter C=15, parameter K=8) (input clk, input rst, input [C-1:0] ocu_val, output reg sal_val, output reg [3:0] sal_c, output reg [K:0] sal_n);
  reg [C-1:0] count[C];
  reg [K:0] next_n;
  integer i;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      for (i = 0; i < C; i = i + 1) begin
        count[i] <= 0;
      end
      sal_val <= 0;
      sal_c <= 4'b0000;
      sal_n <= K+1'd0;
    end else begin
      for (i = 0; i < C; i = i + 1) begin
        count[i] <= count[i];
      end
      if (sal_val == 0 && next_n > 0) begin
        sal_val <= 1;
        sal_c <= sal_c + 4'd1;
        sal_n <= sal_n - K+1'd1;
      end else if (sal_val == 1 && next_n == 0) begin
        sal_val <= 0;
        for (i = 0; i < C; i = i + 1) begin
          count[i] <= ocu_val & {K{ocu_val[i]}};
        end
        sal_c <= 4'b0000;
        sal_n <= (C-1+1) << K;
      end else if ({sal_val, next_n} == 2'b01) begin
        for (i = 0; i < C; i = i + 1) begin
          count[i] <= count[i] + ocu_val & {K{ocu_val[i]}};
        end
      end else if ({sal_val, next_n} == 2'b10 && sal_c != C-1) begin
        for (i = 0; i < C; i = i + 1) begin
          count[i] <= count[i];
        end
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) next_n <= K+1'd0;
    else if ({sal_val, next_n} == 2'b10 && sal_c == C-1) next_n <= K+1'd0;
    else if ({sal_val, next_n} == 2'b01) next_n <= next_n - K+1'd1;
  end
endmodule
