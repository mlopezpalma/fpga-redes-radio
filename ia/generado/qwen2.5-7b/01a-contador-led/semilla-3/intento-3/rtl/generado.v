module led_respira #(parameter N=25, parameter W=8) (input clk, input rst, output reg led_parpadeo, output reg led_respira);
  reg [N-1:0] cuenta;
  
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      cuenta <= 0;
      led_parpadeo <= 0;
      led_respira <= 0;
    end else begin
      // Contador libre de N bits que suma 1 por ciclo
      if (cuenta == (2**N)-1) begin
        cuenta <= 0;
      end else begin
        cuenta <= cuenta + 1;
      end
      
      // Calcular brillo
      reg [W-1:0] brillo;
      if ((cuenta >> (N - 1)) & 1) begin
        brillo = ~((cuenta >> (N - 2 - W)) & ((1 << W) - 1));
      end else begin
        brillo = (cuenta >> (N - 2 - W)) & ((1 << W) - 1);
      end
      
      // Salidas registradas
      led_parpadeo <= (cuenta >> (N - 1)) & 1;
      led_respira <= (cuenta < brillo);
    end
  end
endmodule
