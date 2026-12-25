module sistolico_rc #(
    parameter R = 2,
    parameter C = 6,
    parameter W = 8,
    parameter ACC = 24
)(input clk, rst, ent_val, ent_pri, ent_ult, a_col[R*W-1:0], b_fila[C*W-1:0],
  output reg sal_val, c[R*C*ACC-1:0]);
  localparam K = C - 1;
  reg [W-1:0] a_reg [R-1:0][K];
  reg [W-1:0] b_reg [C-1:0][K];
  wire [ACC-1:0] prod [R-1:0][C-1:0];
  reg [ACC-1:0] c_reg [R-1:0][C-1:0];

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      for (integer i = 0; i < R; i = i + 1) begin
        a_reg[i][K] <= 0;
      end
      for (integer j = 0; j < C; j = j + 1) begin
        b_reg[j][K] <= 0;
      end
      c_reg <= 0;
    end else if (ent_val && !ent_ult) begin
      for (integer i = 0; i < R; i = i + 1) begin
        a_reg[i][ent_pri] <= a_col[W*i:W*(i+1)-1];
      end
      for (integer j = 0; j < C; j = j + 1) begin
        b_reg[j][ent_pri] <= b_fila[W*j:W*(j+1)-1];
      end
    end else if (!ent_val && ent_ult) begin
      sal_val <= 1;
    end else if (ent_val && ent_ult) begin
      for (integer i = 0; i < R; i = i + 1) begin
        a_reg[i][K] <= a_col[W*i:W*(i+1)-1];
      end
      for (integer j = 0; j < C; j = j + 1) begin
        b_reg[j][K] <= b_fila[W*j:W*(j+1)-1];
      end
    end else if (!ent_val && !ent_ult) begin
      sal_val <= 0;
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      c_reg <= 0;
    end else if (ent_val && ent_pri == K-1) begin
      for (integer i = 0; i < R; i = i + 1) begin
        for (integer j = 0; j < C; j = j + 1) begin
          prod[i][j] <= a_reg[i][K] * b_reg[j][K];
        end
      end
    end else if (!ent_val && ent_pri == K-1) begin
      for (integer i = 0; i < R; i = i + 1) begin
        for (integer j = 0; j < C; j = j + 1) begin
          c_reg[i][j] <= prod[i][j];
        end
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      sal_val <= 0;
    end else if (!ent_val && ent_ult) begin
      sal_val <= 1;
    end
  end

  always @(posedge clk) begin
    for (integer i = 0; i < R*C*ACC; i = i + ACC) begin
      c[i+ACC-1:i] <= c_reg[(i/ACC)%R][(i%ACC)/W];
    end
  end
endmodule
