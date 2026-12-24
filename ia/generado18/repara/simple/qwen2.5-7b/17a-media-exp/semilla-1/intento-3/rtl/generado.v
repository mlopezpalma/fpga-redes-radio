module media_exp #(
  parameter W = 16,
  parameter K = 4,
  parameter G = 4
) (
  input  logic clk,
  input  logic rst,
  input  logic x_val,
  input  logic [W-1:0] x,
  output logic [W-1:0] y,
  output logic        y_val
);
  localparam W_G = W + G;
  logic signed [W_G-1:0] acc;

  // Synchronizer for rst and x_val to ensure correct behavior during reset
  always_ff @(posedge clk, posedge rst) begin
    if (rst) begin
      acc <= '0;
      y_val <= 0;
    end else if (x_val) begin
      logic signed [W_G+1:0] diff;
      diff = {x, 1'b0} << G - acc;
      acc <= acc + (diff >> K);
    end
  end

  // Generate y and y_val on each clock edge
  always_ff @(posedge clk) begin
    if (!rst) begin
      y <= (acc + (1 << (G-1))) >> G;
      y_val <= x_val;
    end else begin
      y <= '0;
      y_val <= 0;
    end
  end
endmodule
