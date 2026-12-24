module fir_ts (
  input wire clk,
  input wire rst,
  input signed [15:0] x,
  input wire x_val,
  output reg signed [15:0] y,
  output reg y_val
);

parameter N = 41;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 34;
parameter WO = 16;
parameter SIMETRICO = 1;

reg [15:0] xr;
wire signed [51:0] p [0:N-1];
reg [33:0] s [0:N];
reg v1, v2, v3;

initial begin
  $readmemh("fir_coef.hex", C);
end

always @(posedge clk or posedge rst) begin
  if (rst) begin
    xr <= 16'b0;
    for (genvar k = 0; k < N; k = k + 1) begin : init_s
      assign s[k] = 34'b0;
    end
    v1 <= 0;
    v2 <= 0;
    v3 <= 0;
    y_val <= 0;
  end else begin
    xr <= x;
    for (genvar k = 0; k < N; k = k + 1) begin : prod
      p[k] <= {x, 16'b0} * C[k];
    end
    v2 <= v1;
    v3 <= v2;
    y_val <= v3;
    if (!rst) begin
      for (genvar k = 0; k < N; k = k + 1) begin : sum
        int j = k;
        if (k >= M) j = N - 1 - k;
        s[k] <= (k == 0) ? {s[k+1][33:0], p[j][51:34]} : {s[k][33:0], p[j][51:34]};
      end
      reg [39:0] r = {s[0][WA+:1], 2'b0} + {1'b0, 2**(FRAC-1)};
      if (r > 65535) y <= -32768;
      else if (r < -65536) y <= 32767;
      else y <= r[WO+:1:WO];
    end
  end
end

parameter [N-1:0] M = (N + 1) / 2 * SIMETRICO + N * (1 - SIMETRICO);
reg signed [51:0] C [0:N-1];

initial begin
  $readmemh("fir_coef.hex", C);
end

endmodule
