module led_respira #(
  parameter N = 25,
  parameter W = 8
)(
  input wire clk,
  input wire rst,
  output reg led_parpadeo,
  output reg led_respira
);

reg [N-1:0] cuenta;
reg [W-1:0] brillo;

initial begin
  cuenta = 0;
end

always @(posedge clk or posedge rst) begin
  if (rst) begin
    cuenta <= 0;
  end else begin
    if (cuenta == (1 << N) - 1) begin
      cuenta <= 0;
    end else begin
      cuenta <= cuenta + 1;
    end
  end
end

assign brillo = ~({{W{cuenta[N-2:0]}}[N-2-W+1:N-2]} | {cuenta[N-2], {W-1{1'b0}}}) ^ (cuenta[N-1]);

always @(posedge clk or posedge rst) begin
  if (rst) begin
    led_parpadeo <= 0;
    led_respira <= 0;
  end else begin
    led_parpadeo <= cuenta[N-1];
    led_respira <= (cuenta[W-1:0] < brillo);
  end
end

endmodule
