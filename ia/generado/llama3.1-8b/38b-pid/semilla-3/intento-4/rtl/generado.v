module pid(
  input  clk,
  input  rst,
  input  en,
  input  [16-1:0] cons, med,
  output reg [18-1:0] e, de,
  input  [12-1:0] kp, ki, kd,
  input  aw,
  output reg [(1000*2)-1:0] u
);

reg [48-1:0] acc;
reg [18+1-1:0] pt, inc, dprod;
reg [18+1-1:0] sat_alto, sat_bajo;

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
        acc <= {acc[48-2:0], acc[48-1] + inc};
      else
        acc <= acc;

      dprod <= kd * de;
      dfil <= {dfil[18+1-3:0], (dprod - dfil) >> 2};

      v <= pt + acc + dfil;
      vr <= (v + (1 << (12-1))) >> 12;
      sat_alto <= int'(vr > 1000);
      sat_bajo <= int'((~(vr < -1000)) && (~sat_bajo));

      u <= $signed({vr[(1000*2)-1:0], 1'b1});
    end

endmodule
