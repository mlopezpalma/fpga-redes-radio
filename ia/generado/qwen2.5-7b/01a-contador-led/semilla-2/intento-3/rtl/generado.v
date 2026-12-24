module led_respira #(parameter N=25, parameter W=8) (input clk, input rst, output reg led_parpadeo, output reg led_respira);
  reg [N-1:0] cuenta;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst)
      cuenta <= 0;
    else
      cuenta <= cuenta + 1;
  end

  wire [W-1:0] brillo = {W{cuenta[N-W+1:N-2][N-W-1]} ^ (!cuenta[N-1])};

  always_ff @(posedge clk or posedge rst) begin
    if (rst)
      led_parpadeo <= 0;
    else
      led_parpadeo <= cuenta[N-1];
    
    if (rst)
      led_respira <= 0;
    else
      led_respira <= (cuenta[W-1:0] < brillo);
  end
endmodule
