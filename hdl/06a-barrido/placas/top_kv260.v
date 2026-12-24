// 06a-barrido en la Kria KV260 (solo Vivado). La portadora no da reloj al PL:
// se toma pl_clk0 del PS a través de la primitiva PS8 y de un BUFG_PS. Su
// frecuencia la fija el software del PS. 6 LED y un botón en el PMOD.
module top_kv260 (
    output wire [5:0] pmod_led,      // módulo PMOD de LED, se encienden a 1
    input  wire       pmod_boton,    // botón externo, pulsado = 1
    output wire       fan_en_b       // ventilador: 0 = encendido
);
    wire [3:0] plclk;
    wire clk, rst, pausa;
    PS8 ps (.PLCLK(plclk));
    BUFG_PS bufg (.I(plclk[0]), .O(clk));
    arranque a (.clk(clk), .pulsado(1'b0), .rst(rst));
    barrido #(.N_LED(6), .DIV(10000000), .M(21)) u (
        .clk(clk), .rst(rst), .boton(pmod_boton), .led(pmod_led), .pausa(pausa));
    assign fan_en_b = 1'b0;
endmodule
