module pid(
  input  clk,
  input  rst,
  input  en,
  input  [W-1:0] cons, med,
  output reg [C-1:0] e, de,
  input  [F-1:0] kp, ki, kd,
  input  aw,
  output reg [(UMAX*2)-1:0] u
);

reg [WA-1:0] acc;
reg [WP-1:0] pt, inc, dprod;
reg [WP-1:0] sat_alto, sat_bajo;

wire v;

assign e = cons - med;
assign de = med_ant - med;

always @(posedge clk)
  if (rst)
    begin
      acc <= 'b0;
      med_ant <= cons;
      sat_alto <= 'b0;
      sat_bajo <= 'b0;
    end
  else if (en)
    begin
      pt <= kp * e;
      inc <= ki * e;
      para <= aw && ((sat_alto && e > 0) || (sat_bajo && e < 0));
      if (!para)
        acc <= {acc[WA-2:0], acc[WA-1] + inc};
      else
        acc <= acc;

      dprod <= kd * de;
      dfil <= {dfil[WP-3:0], (dprod - dfil) >> FD};

      v <= pt + acc + dfil;
      vr <= (v + (1 << (F-1))) >> F;
      sat_alto <= int'(vr > UMAX);
      sat_bajo <= int'((~(vr < -UMAX)) && (~sat_bajo));

      u <= $signed({vr[(UMAX*2)-1:0], 1'b1});
    end

endmodule
