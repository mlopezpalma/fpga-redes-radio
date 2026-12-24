// Contador libre, LED que parpadea y LED que «respira» con PWM.
// N: bits del contador (parpadeo a f_clk/2^N); W: bits del PWM.
// Requiere N >= 2*W + 1 para que la rampa y el PWM no compartan bits.
module led_respira #(
    parameter N = 25,
    parameter W = 8
) (
    input  wire clk,
    input  wire rst,
    output reg  led_parpadeo,
    output reg  led_respira
);
    reg  [N-1:0] cuenta;
    // diente de sierra rápido: el periodo del PWM son 2^W ciclos
    wire [W-1:0] fase_pwm = cuenta[W-1:0];
    // rampa lenta: los W bits bajo el bit alto
    wire [W-1:0] rampa = cuenta[N-2 -: W];
    // triángulo: la segunda mitad de la vuelta baja (complemento de la rampa)
    wire [W-1:0] brillo = cuenta[N-1] ? ~rampa : rampa;

    always @(posedge clk) begin
        if (rst) begin
            cuenta       <= {N{1'b0}};
            led_parpadeo <= 1'b0;
            led_respira  <= 1'b0;
        end else begin
            cuenta       <= cuenta + 1'b1;
            led_parpadeo <= cuenta[N-1];
            led_respira  <= (fase_pwm < brillo);
        end
    end
endmodule
