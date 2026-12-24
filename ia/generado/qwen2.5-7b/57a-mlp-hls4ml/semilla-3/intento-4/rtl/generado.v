module mlp;
  parameter N0 = 64;
  parameter N1 = 16;
  parameter N2 = 10;
  parameter RF = 8;

  input clk;
  input rst_n;
  input [5:0] x_valido;
  output reg x_listo;
  input [319:0] x;
  output reg z_valido;
  output reg [20:0] z;

  // Weights and biases
  localparam W1_W = 8;
  localparam W1_I = 3;
  localparam W1_A = AP_RND | AP_SAT;
  localparam W1_T = ap_fixed<W1_W, W1_I, W1_A>;
  localparam W2_W = 21;
  localparam W2_I = 12;
  localparam W2_A = AP_RND | AP_SAT;
  localparam W2_T = ap_fixed<W2_W, W2_I, W2_A>;

  // Input and output types
  localparam X_W = 5;
  localparam X_I = 1;
  localparam X_T = ap_ufixed<X_W, X_I>;
  localparam Z_W = 20;
  localparam Z_I = 11;
  localparam Z_T = ap_fixed<Z_W, Z_I>;

  // ReLU parameters
  localparam B1_W = 4;
  localparam B1_I = 3;
  localparam B1_A = AP_RND | AP_SAT;
  localparam B1_T = ap_ufixed<B1_W, B1_I, B1_A>;
  localparam desp_b1 = 0;
  localparam desp_h = 4;
  localparam bits_h = 8;

  // Weights and biases
  W1_T W1 [N1-1:0];
  B1_T b1 [N1-1:0];
  W2_T W2 [N2-1:0];
  B1_T b2 [N2-1:0];

  // Internal signals
  reg [55:0] a1;
  reg [7:0] desp_b2;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      x_listo <= 0;
      z_valido <= 0;
      z <= 0;
      a1 <= 0;
    end else begin
      if (x_valido == 1) begin
        // Compute a1
        for (genvar i = 0; i < N0; i++) begin
          assign a1[i*8+7:i*8] = x[i*5+4:i*5] * W1[i];
        end
        a1 += b1 << desp_b1;

        // Apply ReLU
        for (genvar j = 0; j < N1; j++) begin
          if (a1[j*8+7:j*8] > 0) begin
            assign a1[j*8+7:j*8] = (1 << bits_h) - 1;
          end else if (a1[j*8+7:j*8] < 0) begin
            assign a1[j*8+7:j*8] = 0;
          end
        end

        // Compute z
        for (genvar k = 0; k < N2; k++) begin
          z_valido[k] <= 1;
          assign z[k*21+20:k*21] = a1 >> desp_h * W2[k] + b2[k] << desp_b2;
        end

        x_listo <= 1;
      end else begin
        x_listo <= 0;
        z_valido <= 0;
        z <= 0;
      end
    end
  end

endmodule
