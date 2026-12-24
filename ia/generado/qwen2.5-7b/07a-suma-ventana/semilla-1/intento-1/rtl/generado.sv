module suma_ventana (
  input wire clk, rst,
  input wire ent_val,
  input wire signed [W-1:0] x,
  output reg sal_val,
  output reg signed [W+$clog2(N)-1:0] y
);
  parameter int W = 12, N = 8, ARQ = 2;
  reg [W-1:0] buffer [N-1:0];
  wire [W+$clog2(N):0] sum;

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      sal_val <= 0;
      y <= 0;
      for (int i = 0; i < N; i = i + 1) buffer[i] <= 0;
    end else if (ent_val) begin
      for (int i = 0; i < N-1; i = i + 1) buffer[i] <= buffer[i+1];
      buffer[N-1] <= x;
    end
  end

  always_comb begin
    sum = {W+1{1'b0}};
    case (ARQ)
      0: for (int i = 0; i < N; i = i + 1) sum += buffer[i];
      1: begin
        reg [W+$clog2(N):0] s;
        s = {W+1{1'b0}};
        for (int i = 0; i < N/2; i = i + 1) begin
          s += buffer[i] + buffer[N-1-i];
        end
        sum <= s;
      end
      2: begin
        reg [W+$clog2(N):0] s, t;
        s = {W+1{1'b0}};
        for (int i = 0; i < N/4; i = i + 1) begin
          t = buffer[i*2] + buffer[i*2+1];
          s += t + buffer[N-1-i*2] + buffer[N-1-i*2-1];
        end
        sum <= s;
      end
    endcase
  end

  always_ff @(posedge clk) sal_val <= (sum[W+$clog2(N)] == 1'b1);
  assign y = {W{sal_val}} ? sum : 0;

endmodule
