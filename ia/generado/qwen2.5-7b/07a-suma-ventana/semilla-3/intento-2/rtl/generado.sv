module suma_ventana #(
  parameter int W = 12,
  parameter int N = 8,
  parameter int ARQ = 2
) (
  input wire clk,
  input wire rst,
  input wire ent_val,
  input wire [W-1:0] x,
  output reg sal_val,
  output reg signed [W+$clog2(N)-1:0] y
);

  localparam int LOG_N = $clog2(N);
  reg signed [W+LOG_N-1:0] sum_reg;

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      sal_val <= 0;
      y <= 0;
      for (int i = 0; i < N; i = i + 1) begin
        sum_reg[i+LOG_N:W] <= 0;
      end
    end else if (ent_val) begin
      case (ARQ)
        0: begin
          for (int i = 0; i < N-1; i = i + 1) begin
            sum_reg[W+i] <= sum_reg[W+i+1] + x;
          end
        end
        1: begin
          sum_reg[0:W] <= {sum_reg[W+LOG_N-1], sum_reg[W+LOG_N-2:0] + x};
          for (int i = 1; i < N-1; i = i + 1) begin
            sum_reg[i*2+:2] <= sum_reg[(i+1)*2+:2];
          end
        end
        2: begin
          sum_reg[0:W] <= {sum_reg[W+LOG_N-1], sum_reg[W+LOG_N-2:0] + x};
          for (int i = 1; i < N-1; i = i + 1) begin
            sum_reg[i*2+:2] <= sum_reg[(i+1)*2+:2];
          end
        end
      endcase
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) sal_val <= 0;
    else if (ent_val && !sal_val) sal_val <= 1;
  end

  always @(posedge clk) begin
    if (!ent_val && sal_val)
      y <= sum_reg[W+LOG_N-1:W];
  end

endmodule
