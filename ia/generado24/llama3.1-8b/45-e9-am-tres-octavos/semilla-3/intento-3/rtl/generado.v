// am_tres_octavos.v
module am_tres_octavos #(
  parameter W = 16,
  parameter K = 10,
  parameter F = 8
) (
  input clk,
  input rst,
  input signed [W-1:0] i_ent, // <--- Cambiado a i_ent
  input signed [W-1:0] q_ent, // <--- Cambiado a q_ent
  output reg signed [W+3:0] val_sal, // <--- Cambiado a W+3 y nombre a val_sal
  output reg signed [W+1:0] env_sal,
  output reg signed [W+3:0] audio // <--- Cambiado a W+3
);

reg signed [F-1:0] v;
reg signed [K-1:0] e1;

always @(posedge clk) begin
  if (rst) begin
    val_sal <= 'b0;
    env_sal <= 'b0;
    audio <= 'b0;
  end else begin
    val_sal <= {v, {16{1'b0}}};
    env_sal <= v + ((e1 << F-1) >> F);
    audio <= (v + (1 << (F - 1))) >> F;
  end
end

reg signed [W-1:0] mx, mn;

always @(posedge clk) begin
  if (rst) begin
    mx <= 'b0;
    mn <= 'b0;
  end else begin
    mx <= $signed({i_ent[W-1:0], 1'b0} > {q_ent[W-1:0], 1'b0} ? i_ent : q_ent);
    mn <= $signed({i_ent[W-1:0], 1'b0} < {q_ent[W-1:0], 1'b0} ? i_ent : q_ent);
  end
end

always @(posedge clk) begin
  if (rst) begin
    e1 <= 'b0;
  end else begin
    v <= v - (v >> K) + ((mx + ((3 * mn) >> 3)) << F-1) >> F;
    e1 <= mx + ((3 * mn) >> 3);
  end
end

endmodule
