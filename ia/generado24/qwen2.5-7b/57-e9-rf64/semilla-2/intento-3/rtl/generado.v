module mlp_hls4ml #(parameter BZ=21) (
  input clk,
  input rst,
  input [319:0] x,
  input x_valido,
  output x_listo,
  output reg [10*BZ-1:0] z,
  output reg z_valido
);
  parameter W1_W = 8;
  parameter W2_W = 8;
  parameter B1_B = 3;
  parameter B2_B = 3;
  localparam A1_FRAC = 5 - B1_B;
  localparam A2_FRAC = 6 - B2_B;
  localparam H_BITS = 16; // bits para h
  localparam Z_FRAC = 4;  // fracción de z

  reg [319:0] x_reg;
  wire x_listo_wire;

  reg [W1_W-1:0] W1 [N1-1:0][N0-1:0];
  reg [B1_B-1:0] b1 [N1-1:0];
  reg [W2_W-1:0] W2 [N2-1:0][N1-1:0];
  reg [B2_B-1:0] b2 [N2-1:0];

  integer k;
  wire [H_BITS-1:0] h [N1-1:0];
  reg [Z_FRAC+H_BITS-1:0] z_intermedio [N2-1:0];

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      x_listo_wire <= 1;
      x_valido_reg <= 0;
    end else if (x_valido && !x_listo_wire) begin
      x_listo_wire <= 0;
      x_valido_reg <= 1;
    end else if (!x_valido && !x_listo_wire) begin
      x_listo_wire <= 1;
      x_valido_reg <= 0;
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      for (k = 0; k < N2; k = k + 1) begin
        z_intermedio[k] <= 0;
      end
    end else if (!x_valido && x_listo_wire) begin
      for (k = 0; k < N2; k = k + 1) begin
        z_intermedio[k] <= z_intermedio[k][Z_FRAC+H_BITS-1:BZ];
      end
    end
  end

  always @(*) begin
    h[0] = 0;
    for (k = 0; k < N1; k = k + 1) begin
      h[k] = 0;
      for (integer i = 0; i < N0; i = i + 1) begin
        h[k] = h[k] + W1[k][i] * x[i];
      end
      h[k] = h[k] + b1[k] << B1_B;
    end
    for (k = 0; k < N2; k = k + 1) begin
      z_intermedio[k] = 0;
      for (integer j = 0; j < N1; j = j + 1) begin
        z_intermedio[k] = z_intermedio[k] + W2[k][j] * h[j];
      end
      z_intermedio[k] = z_intermedio[k] + b2[k] << B2_B;
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      for (k = 0; k < N1; k = k + 1) begin
        h[k] <= 0;
      end
      for (k = 0; k < N2; k = k + 1) begin
        z_intermedio[k] <= 0;
      end
    end else if (!x_valido && x_listo_wire) begin
      for (k = 0; k < N1; k = k + 1) begin
        h[k] <= 0;
        for (integer i = 0; i < N0; i = i + 1) begin
          h[k] = h[k] + W1[k][i] * x[i];
        end
        h[k] = h[k] + b1[k] << B1_B;
      end
      for (k = 0; k < N2; k = k + 1) begin
        z_intermedio[k] <= 0;
        for (integer j = 0; j < N1; j = j + 1) begin
          z_intermedio[k] = z_intermedio[k] + W2[k][j] * h[j];
        end
        z_intermedio[k] = z_intermedio[k] + b2[k] << B2_B;
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      for (k = 0; k < N1; k = k + 1) begin
        h[k] <= 0;
      end
      for (k = 0; k < N2; k = k + 1) begin
        z_intermedio[k] <= 0;
      end
    end else if (!x_valido && x_listo_wire) begin
      for (k = 0; k < N1; k = k + 1) begin
        h[k] <= 0;
        for (integer i = 0; i < N0; i = i + 1) begin
          h[k] = h[k] + W1[k][i] * x[i];
        end
        h[k] = h[k] + b1[k] << B1_B;
      end
      for (k = 0; k < N2; k = k + 1) begin
        z_intermedio[k] <= 0;
        for (integer j = 0; j < N1; j = j + 1) begin
          z_intermedio[k] = z_intermedio[k] + W2[k][j] * h[j];
        end
        z_intermedio[k] = z_intermedio[k] + b2[k] << B2_B;
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      for (k = 0; k < N2; k = k + 1) begin
        z_reg[k] <= 0;
      end
    end else if (!x_valido && x_listo_wire) begin
      for (k = 0; k < N2; k = k + 1) begin
        z_reg[k] <= z_intermedio[k][Z_FRAC+H_BITS-1:BZ];
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      z_valido <= 0;
    end else if (!x_valido && x_listo_wire) begin
      z_valido <= 1;
    end else begin
      z_valido <= 0;
    end
  end

endmodule
