// Aleatorizador de polinomio x^7 + x^4 + 1 (IEEE 802.11, DVB), un bit por ciclo.
// r[k] guarda el bit de hace k+1 ciclos. Dos modos, elegidos en marcha:
//   autosinc = 0: aditivo, un LFSR libre que se suma al dato (el mismo circuito
//                 aleatoriza y deshace; los dos extremos cargan la misma semilla);
//   autosinc = 1: autosincronizado; entra la salida (aleatorizar) o la entrada
//                 (deshacer = 1). No necesita semilla, pero multiplica los errores.
module aleatorizador (
    input  wire       clk,
    input  wire       rst,
    input  wire       carga,      // carga la semilla (aditivo)
    input  wire [6:0] semilla,
    input  wire       autosinc,
    input  wire       deshacer,
    input  wire       x_val,
    input  wire       x,
    output reg        y,
    output reg        y_val
);
    reg  [6:0] r;
    wire       t = r[3] ^ r[6];                        // x^4 y x^7
    wire       sal = x ^ t;
    wire       entra = autosinc ? (deshacer ? x : sal) : t;

    always @(posedge clk) begin
        if (rst) begin
            r <= 7'h7F;
            y_val <= 1'b0;
        end else begin
            if (carga)
                r <= semilla;
            else if (x_val)
                r <= {r[5:0], entra};
            y_val <= x_val && !carga;
        end
        y <= sal;
    end
endmodule
