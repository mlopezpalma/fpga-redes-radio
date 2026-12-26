module modulador_iq #(parameter W=12)(input clk, rst, input signed [W-1:0] i, input signed [W-1:0] q, input [31:0] fcw, output reg signed [W+1:0] y);
  // Import NCO module
  import modelo_43a_nco from "hdl/43a-nco/modelo.py";
  
  wire signed [R-1:0] s;
  wire signed [R-1:0] c;
  reg signed [W+15:0] y_reg;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      y <= 0;
      y_reg <= 0;
    end else begin
      s, c = NCO.nco(fcw, i.size());
      y_reg = ((i * c - q * s + (1 << W)) >> R);
      y <= y_reg[W+1:W];
    end
  end
endmodule

// NCO module from hdl/43a-nco/modelo.py (bitwise equivalent)
module modelo_43a_nco(input [31:0] fcw, input signed [W-1:0] len, output reg signed [R-1:0] s, output reg signed [R-1:0] c);
  // Parameters
  parameter W = 12;
  parameter R = 15;

  // Internal signals and logic for NCO implementation
  reg signed [W+7:0] phase_reg;
  reg signed [W+9:0] freq_reg;
  wire signed [R-1:0] sin_val, cos_val;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      phase_reg <= 0;
      freq_reg <= 2**W * fcw / 2**32;
    end else begin
      phase_reg <= phase_reg + freq_reg;
      sin_val = $signed({{W+1{1'b0}}, phase_reg[2*W+9:W+1]});
      cos_val = $signed({{W+1{1'b0}}, (phase_reg >> W)[2*W+9:W+1]});
    end
  end

  assign s = sin_val;
  assign c = cos_val;
endmodule
