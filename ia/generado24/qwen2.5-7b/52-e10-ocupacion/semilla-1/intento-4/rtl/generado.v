module sistolico_ocup #(
  parameter N = 4,
  parameter W = 8,
  parameter ACC = 24
)(clk, rst, ent_val, ent_pri, ent_ult, a_col, b_fila, sal_val, c, total, utiles);
  input clk;
  input rst;
  input ent_val;
  input ent_pri;
  input ent_ult;
  input [N*W-1:0] a_col;
  input [N*W-1:0] b_fila;
  output reg sal_val;
  output [N*N*ACC-1:0] c;
  output reg [31:0] total, utiles;

  reg [31:0] k;
  reg [N-1:0][W-1:0] a[N-1:0];
  reg [N-1:0][W-1:0] b[N-1:0];
  reg [ACC-1:0] c_reg[(N*N)-1:0];
  reg [31:0] ciclo;
  reg [31:0] Ks[(N*N)-1:0];

  always @(posedge clk) begin
    if (rst) begin
      k <= 0;
      total <= 0;
      utiles <= 0;
      ciclo <= 0;
      sal_val <= 0;
      for (integer i = 0; i < N*N; i = i + 1) begin
        Ks[i] <= 0;
        c_reg[i] <= 0;
      end
    end else if (ent_val) begin
      k <= k + 1;
      ciclo <= ciclo + 1;
      for (integer i = 0; i < N; i = i + 1) begin
        a[i][W-1:0] <= {a_col[(i+1)*W-1:(i)*W], a_col[(N*i+N-1)*W]};
        b[i][W-1:0] <= {b_fila[(i+1)*W-1:(i)*W], b_fila[(N*i+N-1)*W]};
      end
      for (integer i = 0; i < N*N; i = i + 1) begin
        if (i < N || i >= N*(N-1)) c_reg[i] <= 0;
        else c_reg[i] <= a[i-N][W-1:0] * b[i-N][W-1:0];
      end
      sal_val <= k == N*N - 1;
    end
  end

  always @(posedge clk) begin
    if (rst || ent_val && k == N*N-1) begin
      for (integer i = 0; i < N*N; i = i + 1) begin
        c[i*ACC+ACC-1:i*ACC] <= c_reg[i];
        if (i >= N && i < N*(N-1)) utiles <= utiles + 1;
      end
      total <= ciclo - 2*N + 2 + 2; // R = 2
    end
  end

endmodule
