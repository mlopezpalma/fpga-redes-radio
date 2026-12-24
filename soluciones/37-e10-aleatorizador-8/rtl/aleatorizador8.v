// Ejercicio 32.10: el aleatorizador x^7 + x^4 + 1 de 37c con ocho bits por ciclo.
// Una función hace ocho pasos del circuito de un bit (el bit 0 primero) y la
// síntesis la reduce a XOR de dos y tres entradas, como el CRC paralelo.
module aleatorizador8 (
    input  wire       clk,
    input  wire       rst,
    input  wire       carga,
    input  wire [6:0] semilla,
    input  wire       autosinc,
    input  wire       deshacer,
    input  wire       x_val,
    input  wire [7:0] x,
    output reg  [7:0] y,
    output reg        y_val
);
    reg [6:0] r;

    function [14:0] ocho_pasos(input [6:0] r0, input [7:0] xx,
                               input a, input d);   // {r nuevo, y}
        integer i;
        reg [6:0] rr;
        reg [7:0] yy;
        reg t, ent;
        begin
            rr = r0;
            for (i = 0; i < 8; i = i + 1) begin
                t = rr[3] ^ rr[6];
                yy[i] = xx[i] ^ t;
                ent = a ? (d ? xx[i] : yy[i]) : t;
                rr = {rr[5:0], ent};
            end
            ocho_pasos = {rr, yy};
        end
    endfunction

    wire [14:0] sig = ocho_pasos(r, x, autosinc, deshacer);

    always @(posedge clk) begin
        if (rst) begin
            r <= 7'h7F;
            y_val <= 1'b0;
        end else begin
            if (carga)
                r <= semilla;
            else if (x_val)
                r <= sig[14:8];
            y_val <= x_val && !carga;
        end
        y <= sig[7:0];
    end
endmodule
