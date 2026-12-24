// 06a-barrido en la iCEBreaker: reloj de 12 MHz, 5 LED del PMOD 2
// desprendible, BTN_N (pulsado = 0) para la pausa y BTN1 como reset.
module top_icebreaker (
    input  wire CLK,
    input  wire BTN_N,
    input  wire BTN1,
    output wire LED1, LED2, LED3, LED4, LED5,
    output wire LEDR_N                    // rojo de la placa: en pausa
);
    wire rst, pausa;
    wire [4:0] led;
    arranque a (.clk(CLK), .pulsado(BTN1), .rst(rst));
    barrido #(.N_LED(5), .DIV(1200000), .M(18)) u (
        .clk(CLK), .rst(rst), .boton(~BTN_N), .led(led), .pausa(pausa));
    assign {LED5, LED4, LED3, LED2, LED1} = led;
    assign LEDR_N = ~pausa;
endmodule
