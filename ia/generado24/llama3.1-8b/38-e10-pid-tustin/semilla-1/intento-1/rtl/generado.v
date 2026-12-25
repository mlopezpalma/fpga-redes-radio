module pid_tustin(
  input clk,
  input rst,
  input en,
  input [W-1:0] aw,
  input [C-1:0] cons,
  input signed [F-1:0] med,
  input signed [F-1:0] kp,
  input signed [F-1:0] ki,
  input signed [F-1:0] kd,
  output reg signed [W-1:0] u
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
reg signed [WP+1-1:0] dfil;

wire signed [F-1:0] pt, inc, dprod;
wire signed [WP+1-1:0] v;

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
    pt = kp * med;
    inc = ki * (med + e_ant);
    acc = acc + inc;
    acc = (acc < -(1 << WA)) ? -(1 << WA) : ((acc > (1 << WA)-1) ? (1 << WA)-1 : acc);
    de_ant = med - cons;
    dprod = kd * de_ant;
    dfil = dfil + ((dprod - dfil) >> FD);
    v = pt + acc + dfil;
    sat_alto = (v > UMAX);
    sat_bajo = (v < -UMAX);
    u_reg = (sat_alto || sat_bajo) ? (sat_alto ? UMAX : -UMAX) : v;
  end
end

always @(posedge clk) begin
  if (rst) begin
    val <= 0;
  end else if (en && LATENCIA > 1) begin
    val <= u_reg;
  end
end

endmodule

// Define the width of the accumulator and the width of the integrator
parameter WP = W + 2 + C;

// Define the number of bits for the filtered derivative
parameter FD = 2;

// Define the latency in flancos (5 samples)
parameter LATENCIA = 5;

