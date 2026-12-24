// Reset de arranque: rst vale 1 los primeros 4 ciclos tras configurar la
// FPGA (los biestables empiezan a 0) y mientras se pulse el reset de la placa.
module arranque (
    input  wire clk,
    input  wire pulsado,      // reset de la placa, 1 = pulsado
    output wire rst
);
    reg [3:0] r = 4'b0000;
    always @(posedge clk) r <= pulsado ? 4'b0000 : {r[2:0], 1'b1};
    assign rst = ~r[3];
endmodule
