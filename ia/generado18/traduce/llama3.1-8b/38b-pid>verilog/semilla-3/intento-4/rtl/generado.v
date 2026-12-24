module pid (
  input clk,
  input rst,
  input en,
  input aw,
  input signed [W-1:0] cons,
  input signed [C-1:0] kp,
  input signed [C-1:0] ki,
  input signed [C-1:0] kd,
  output reg signed [W-1:0] u,
  output reg sat,
  output reg val
);

parameter W = 16;
parameter C = 18;
parameter F = 12;
parameter FD = 2;
parameter UMAX = 1000;
parameter WA = 48;

reg signed [WA-1:0] acc;
reg signed [W+1:0] e, de;
reg signed [W-1:0] med_ant;
reg signed [C*2-1:0] prod, pt; // Cambie la dimension de WP a C*2
reg signed [C*2+1:0] dfil;

reg [4:0] fase;

reg sat_alto, sat_bajo;

initial begin
  $readmemh("tabla.hex", u);
end

always @(posedge clk)
begin
  if (rst == 1) begin
    e <= '0;
    de <= '0;
    med_ant <= '0;
    prod <= '0;
    dfil <= '0;
    u <= '0;
    fase <= '0;
    sat <= '0;
    sat_alto <= '0;
    sat_bajo <= '0;
  end
  else begin
    if (en == 1) begin
      if (fase == 5'b00000) begin
        e <= cons - med_ant;
        de <= med_ant - cons;
        med_ant <= cons;
      end
      if (fase[2:0] != 3'b000) prod <= e * kp;
      if (fase[1]) pt <= prod;
      if (fase[2]) acc <= acc + pt;
      if (fase[3]) dfil <= dfil + (prod - dfil >> FD);
      if (fase[4]) begin
        if (dfil > UMAX) begin
          u <= UMAX;
          sat <= 1'b1;
          sat_alto <= 1'b1;
          sat_bajo <= '0;
        end
        else if (dfil < -UMAX) begin
          u <= -UMAX;
          sat <= 1'b1;
          sat_alto <= '0;
          sat_bajo <= 1'b1;
        end
        else begin
          u <= dfil[C*2-1:C*2];
          sat <= 1'b0;
          sat_alto <= 1'b0;
          sat_bajo <= 1'b0;
        end
      end
    end

    fase <= {fase[3:0], (en && (fase != 5'b00000))};
    val <= fase[4];

  end
end
endmodule
