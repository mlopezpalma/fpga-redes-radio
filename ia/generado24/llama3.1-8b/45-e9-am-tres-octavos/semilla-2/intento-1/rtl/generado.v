module am_tres_octavos #(parameter W=16, K=10, F=8) (
  input clk,
  input rst,
  input signed [W-1:0] i_ent,
  input signed [W-1:0] q_ent,
  output signed [W+1:0] val_sal,
  output signed [W+1:0] env_sal,
  output signed [W+3:0] audio
);

reg signed [W-1:0] e1;
reg signed [W-1:0] v;
reg signed [W+1:0] val_ent;
reg signed [W+1:0] env;

always @(posedge clk) begin
  if (rst) begin
    e1 <= 0;
    v <= 0;
    val_ent <= 0;
    env <= 0;
  end else begin
    val_ent <= i_ent + q_ent;
    env <= envolvente(i_ent, q_ent);
    v <= v - (v >> K) + ((env - e1) << F);
    e1 <= env;
  end
end

always @(posedge clk) begin
  if (rst) begin
    val_sal <= 0;
    env_sal <= 0;
    audio <= 0;
  end else begin
    val_sal <= val_ent + ((v - (v >> F)) << F);
    env_sal <= env + ((env - e1) << F);
    audio <= val_sal + (((val_sal + (1 << (F-1))) >> F) << 3);
  end
end

function signed [W:0] envolvente(input signed [W-1:0] i, input signed [W-1:0] q);
  localparam W = $bits(i);
  reg signed [W:0] ai, aq, mx, mn;
  begin
    ai = abs(i);
    aq = abs(q);
    mx = (ai > aq) ? ai : aq;
    mn = (ai < aq) ? ai : aq;
    envolvente = mx + ((3 * mn) >> 3);
  end
endfunction
