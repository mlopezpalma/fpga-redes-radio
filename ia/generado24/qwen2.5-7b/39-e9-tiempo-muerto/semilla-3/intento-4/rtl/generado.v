module tiempo_muerto #(parameter D=50, parameter CW=6) (input clk, input rst, input pwm, output reg alto, output reg bajo);
  localparam T = 2**CW;
  reg [CW-1:0] cnt;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      alto <= 0;
      bajo <= 0;
      cnt <= 0;
    end else begin
      // Si el pwm cambia de estado, reiniciar el contador y establecer las salidas adecuadas
      if (pwm != cnt[0]) begin
        cnt <= 0;
        alto <= pwm;
        bajo <= ~pwm;
      end else if (cnt < D) begin
        // Incrementar el contador si no se ha alcanzado D ciclos
        cnt <= cnt + 1;
      end
    end
  end
endmodule
