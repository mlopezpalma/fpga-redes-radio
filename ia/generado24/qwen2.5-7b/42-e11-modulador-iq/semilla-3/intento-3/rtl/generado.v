module modulador_iq #(parameter W=12)(input clk, rst, input signed [W-1:0] i, input signed [W-1:0] q, input [31:0] fcw, output reg signed [W+1:0] y);

  // Parámetros
  parameter R = 15;
  parameter LATENCIA = 6;

  // Internal signals and logic for NCO implementation
  reg signed [W+7:0] phase_reg;
  reg signed [W+9:0] freq_reg;
  wire signed [R-1:0] sin_val, cos_val;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      y <= 0;
      y_reg <= 0;
      phase_reg <= 0;
      freq_reg <= 2**W * fcw / 2**32;
    end else begin
      // Update phase register
      phase_reg <= phase_reg + freq_reg;

      // Calculate sine and cosine values
      sin_val = $signed({{W+1{1'b0}}, phase_reg[2*W+9:W+1]});
      cos_val = $signed({{W+1{1'b0}}, (phase_reg >> W)[2*W+9:W+1]});

      // Calculate modulated output
      y_reg = ((i * c - q * s + (1 << W)) >> R);
      y <= y_reg[W+1:W];
    end
  end

  // NCO module implementation
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      phase_reg <= 0;
      freq_reg <= 2**W * fcw / 2**32;
    end else begin
      // Update phase register
      phase_reg <= phase_reg + freq_reg;

      // Calculate sine and cosine values
      sin_val = $signed({{W+1{1'b0}}, phase_reg[2*W+9:W+1]});
      cos_val = $signed({{W+1{1'b0}}, (phase_reg >> W)[2*W+9:W+1]});

      // Assign sine and cosine values
      s <= sin_val;
      c <= cos_val;
    end
  end

endmodule
