module led_respira #(
  parameter N = 25,
  parameter W = 8
) (
  input clk,
  input rst,
  output reg [N-1:0] cuenta,
  output reg led_parpadeo,
  output reg led_respira
);

reg [N-1:0] cuenta_ant;
wire brillo;

always @(posedge clk)
begin
  if (rst)
    begin
      cuenta <= '0;
      led_parpadeo <= 0;
      led_respira <= 0;
    end
  else
    begin
      cuenta <= cuenta + 1;
      if (cuenta[N-1] == 'b1)
        begin
          led_parpadeo <= 0;
          led_respira <= 0;
        end
      else
        begin
          led_parpadeo <= 1;
          led_respira <= ((cuenta[W-1:0] < brillo) && (cuenta[W-1:0] < cuenta_ant[W-1:0]));
        end
    end
end

assign brillo = ((cuenta >>(N - 1 - W)) & ((1 << W) - 1));

always @(posedge clk)
begin
  if (rst)
    begin
      cuenta <= '0;
      cuenta_ant <= '0;
    end
  else
    begin
      cuenta_ant <= cuenta;
    end
end

endmodule
