module pid_tustin(
  input clk,
  input rst,
  input en,
  input [15:0] aw,
  input [17:0] cons,
  input signed [11:0] med,
  input signed [11:0] kp,
  input signed [11:0] ki,
  input signed [11:0] kd,
  output reg signed [15:0] u
);

parameter W = 16;
parameter C = 18;
parameter F = 12;
parameter FD = 2;
parameter UMAX = 1000;
parameter WA = 48;

reg signed [WA-1:0] acc;
reg signed [F-1:0] e_ant, de_ant;
reg signed [C-1:0] sat_alto, sat_bajo;
reg signed [W-1:0] u_reg;
reg signed [16+2+18+1-1:0] dfil;

wire signed [11:0] pt_wire, inc_wire, dprod_wire;
wire signed [16+2+18+1-1:0] v_wire;

always @(posedge clk) begin
  if (rst) begin
    acc <= 0;
    e_ant <= 0;
    de_ant <= 0;
    sat_alto <= 0;
    sat_bajo <= 0;
    u_reg <= 0;
    dfil <= 0;
  end else if (en) begin
    pt_wire = kp * med;
    inc_wire = ki * (med + e_ant);
    acc = acc + inc_wire;
    acc = (acc < -(1 << WA)) ? -(1 << WA) : ((acc > (1 << WA)-1) ? (1 << WA)-1 : acc);
    de_ant = med - cons;
    dprod_wire = kd * de_ant;
    dfil = dfil + ((dprod_wire - dfil) >> FD);
    v_wire = pt_wire + acc + dfil;
    sat_alto = (v_wire > UMAX);
    sat_bajo = (v_wire < -UMAX);
    u_reg = (sat_alto || sat_bajo) ? (sat_alto ? UMAX : -UMAX) : v_wire;
  end
end

reg signed [W-1:0] val;

always @(posedge clk) begin
  if (rst) begin
    val <= 0;
  end else if (en && 5 > 1) begin
    val <= u_reg;
  end
end

endmodule
