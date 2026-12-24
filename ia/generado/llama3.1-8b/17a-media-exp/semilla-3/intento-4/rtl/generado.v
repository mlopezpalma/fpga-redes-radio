module media_exp #(
  parameter W = 16,
  parameter K = 4,
  parameter G = 4
) (
  input  logic clk,
  input  logic rst,
  input  signed [W-1:0] x,
  input  logic x_val,
  output logic signed [W+G-1:0] y,
  output logic y_val,
  output logic valid
);

logic signed [W+G-1:0] acc;
logic signed [W+G-1:0] acc_prev;
logic [W+G-1:0] guardia;

always_ff @(posedge clk) begin
  if (rst) begin
    acc <= 'd0;
    acc_prev <= 'd0;
    y_val <= 'd0;
    valid <= 'd1; // inicialmente válido
  end else begin
    if (x_val) begin
      // acc <- acc + ((x·2^G - acc) >>> K)
      acc <= acc + ((x << G) - acc) >> K;
      assert((-(1 << (W-1)) << G <= acc && acc <= ((1 << (W-1)) - 1) << G));
    end
    // y <- (acc + 2^(G-1)) >>> G,  y_val <- x_val del ciclo anterior
    acc_prev <= acc;
    guardia <= x_val;
  end
end

always_comb begin
  if (!rst) begin
    valid <= 'd0; // no válido después de reset
  end else begin
    if (x_val) begin
      if ((x << G) - acc >= -(1 << K)) begin
        valid <= 'd0;
      end
    end
  end
end

always_comb begin
  y = {acc[G-1+:W], acc[W+:G]};
  y_val = guardia;
end

assign valid = ~valid; // Invertir el valor de valid para que sea 1 cuando sea 0 y viceversa.

endmodule
