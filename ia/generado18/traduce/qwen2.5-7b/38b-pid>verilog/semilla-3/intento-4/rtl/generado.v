module pid #(
  parameter W = 16,
  parameter C = 18,
  parameter F = 12,
  parameter FD = 2,
  parameter UMAX = 1000,
  parameter WA = 48
) (
  input wire clk, rst, en, aw,
  input wire [W-1:0] cons, med,
  input wire [C-1:0] kp, ki, kd,
  output reg [W-1:0] u,
  output reg sat, val
);
  localparam WP = W + 1 + C;
  localparam L = {WA{1'b0}} << F;
  reg [W+1:0] e, de;
  reg [W-1:0] med_ant;
  wire [WP-1:0] prod, pt;
  reg [WA-1:0] acc;
  reg [WP+1:0] dfil;
  reg sat_alto, sat_bajo;
  reg [4:0] fase;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      e <= {W{1'b0}};
      de <= {W{1'b0}};
      med_ant <= {W-1{1'b0}};
      prod <= {WP{1'b0}};
      pt <= {WA+1{1'b0}};
      acc <= {WA{1'b0}};
      dfil <= {WP+1{1'b0}};
      u <= {W{1'b0}};
      fase <= 5'b0;
      sat <= 1'b0;
      sat_alto <= 1'b0;
      sat_bajo <= 1'b0;
      val <= 1'b0;
    end else begin
      if (en) begin
        case ({fase[3:0]})
          4'b0000: begin
            e <= {W{cons[W-1]} - med[W+1:0]};
            de <= {W{med_ant[W-1]} - med[W+1:0]};
            med_ant <= med;
          end
          4'b0001, 4'b0010, 4'b0011: begin
            prod <= e * (fase[2] ? kp : (fase[1] ? ki : kd));
          end
          4'b0100: acc <= {WA{1'b0}};
          4'b0101: dfil <= dfil + ((prod >> FD) - dfil);
          4'b0110: begin
            val <= 1'b1;
            if (prod > L) begin
              u <= UMAX;
              sat <= 1'b1;
              sat_alto <= 1'b1;
              sat_bajo <= 1'b0;
            end else if (prod < -L) begin
              u <= -UMAX;
              sat <= 1'b1;
              sat_alto <= 1'b0;
              sat_bajo <= 1'b1;
            end else begin
              u <= prod[WP-1:WA];
              sat <= 1'b0;
              sat_alto <= 1'b0;
              sat_bajo <= 1'b0;
            end
          end
        endcase
      end
      fase <= {fase[3:0], en ? (fase == 4'b0000) : 1'b0};
    end
  end
endmodule
