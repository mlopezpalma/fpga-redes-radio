// Contador de W bits partido en dos mitades (ejercicio 6.9). La mitad baja
// avisa un ciclo antes de desbordar (lleno) y ese aviso, ya registrado, hace
// contar a la alta: la cadena de acarreo más larga es de max(L, W-L) bits y
// la secuencia es la misma que la de 06b-contador.
module contador_seg #(
    parameter W = 32,
    parameter L = 16          // bits de la mitad baja (2 <= L < W)
) (
    input  wire clk,
    input  wire rst,
    output wire alto
);
    reg [L-1:0]   lo;
    reg [W-L-1:0] hi;
    reg           lleno;      // lo valía 2^L - 2 en el ciclo anterior
    always @(posedge clk)
        if (rst) begin
            lo <= 0; hi <= 0; lleno <= 1'b0;
        end else begin
            lo <= lo + 1'b1;
            lleno <= (lo == {{(L-1){1'b1}}, 1'b0});
            if (lleno) hi <= hi + 1'b1;
        end
    assign alto = hi[W-L-1];
endmodule
