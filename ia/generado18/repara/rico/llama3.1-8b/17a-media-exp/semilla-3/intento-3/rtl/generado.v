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
  output logic y_val
);

logic signed [W+G-1:0] acc;
logic signed [W+G-1:0] acc_prev;
logic [W+G-1:0] guardia;

always_ff @(posedge clk) begin
  if (rst) begin
    acc <= 'd0;
    acc_prev <= 'd0;
    y_val <= 'd0;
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
    y = {acc[G-1+:W], acc[W+:G]};
  end else begin
    // en el flanco siguiente, usar acc de antes del flanco
    y = {acc_prev[G-1+:W], acc_prev[W+:G]};
  end
end

always_comb begin
  if (!rst) begin
    y_val <= 'd0;
  end else begin
    // en el flanco después del reset, usar guardia de antes del flanco
    y_val <= guardia;
  end
end

always_ff @(posedge clk) begin
  if (x_val && !rst) begin
    // en el ciclo siguiente, redondear al más cercano
    acc <= (acc + (1 << (G - 1))) >> G;
  end
end

always_comb begin
  if (!rst) begin
    y = {0[G-1+:W], 0[W+:G]};
  end else begin
    // en el flanco siguiente, usar acc de antes del flanco
    y = {acc_prev[G-1+:W], acc_prev[W+:G]};
  end
end

endmodule
