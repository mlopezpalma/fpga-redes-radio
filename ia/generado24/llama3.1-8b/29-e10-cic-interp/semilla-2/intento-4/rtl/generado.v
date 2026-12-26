module cic_int #(
  parameter R = 8,
  parameter N = 3,
  parameter M = 1,
  parameter WIN = 16,
  parameter WOUT = 16
) (
  input clk,
  input rst,
  input signed [WIN-1:0] x_val,
  output reg signed [WOUT-1:0] y_val
);

localparam LATENCIA = N + 2;
localparam B = WIN + N * $clog2(R*M);
localparam SH = N * $clog2(R*M) - $clog2(R);

reg signed [B-1:0] dl_reg [N-1:0][M-1:0];
reg signed [WOUT-1:0] ig_reg [N-1:0];

always @(posedge clk)
  if (rst)
    begin
      for (int i = 0; i < N; i++)
        dl_reg[i][M-1] <= {{(B-M*[LATENCIA-1]) {1'b0}}, {M {[LATENCIA-1:0]} 1'b0}};
      ig_reg <= {N {1'b0}};
    end
  else begin
    for (int k = 0; k < N; k++)
      dl_reg[k][M-1] <= x_val;
    reg signed [WOUT-1:0] ent;

    always @(posedge clk)
      if (!rst) begin
        for (int i = 0; i < R; i++) begin
          if (i == 0)
            ent <= x_val;
          else
            ent <= 'b0;
          for (int j = 0; j < N; j++)
            ig_reg[j] <= envuelve(ig_reg[j] + ent, WOUT);
        end
      end

    always @(posedge clk)
      if (!rst && R > 1) begin
        y_val <= {WOUT{1'b0}} | envuelve(ig_reg[N-1] >> SH, WOUT);
      end
  end

function [B-1:0] envuelve (input signed [B-1:0] v);
  v &= ((1 << B) - 1);
  if (v[B-1])
    v = v - (1 << B);
  return v;
endfunction
