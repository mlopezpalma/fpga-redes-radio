// Contador libre de W bits: el instrumento para medir la cadena de acarreo.
// Su camino crítico va del bit 0 al bit W-1 a través del acarreo, así que la
// frecuencia máxima que da el informe de tiempos baja al crecer W.
module contador #(
    parameter W = 32
) (
    input  wire clk,
    input  wire rst,      // síncrono, activo a nivel alto
    output wire alto      // bit alto: depende de todos los demás
);
    reg [W-1:0] q;
    always @(posedge clk)
        if (rst) q <= 0;
        else     q <= q + 1'b1;
    assign alto = q[W-1];
endmodule
