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

  // Registros para almacenar las señales retrasadas
  logic prev_x_val;
  assign prev_x_val = x_val;

  always_ff @(posedge clk, posedge rst) begin
    if (rst) begin
      acc <= '0;
      y_val <= 0;
      prev_x_val <= 0;
    end else if (x_val) begin
      logic signed [W_G+1:0] diff;
      diff = {x, 1'b0} << G - acc;
      acc <= acc + (diff >> K);
    end
  end

  always_ff @(posedge clk) begin
    y <= (acc + (1 << (G-1))) >> G;
    if (prev_x_val) begin
      y_val <= 1; // Señal de validez retrasada en dos flancos
    end else begin
      y_val <= 0;
    end
  end
endmodule
