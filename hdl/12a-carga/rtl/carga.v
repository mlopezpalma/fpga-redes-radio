// Carga de prueba para una placa (capítulo 12): K unidades iguales que
// llenan la FPGA. Cada unidad tiene un LFSR, un acumulador que suma su LFSR
// con el de la vecina, y un eslabón de una cadena XOR que lleva la firma.
// Tras CICLOS ciclos se para y la firma queda fija (autoprueba); con
// CICLOS = 0 no se para nunca (prueba de esfuerzo y de consumo).
module carga #(
    parameter K      = 4,           // unidades
    parameter W      = 16,          // bits de cada registro
    parameter POLY   = 16'hB400,    // LFSR de Galois: x^16+x^14+x^13+x^11+1
    parameter CICLOS = 300,         // ciclos hasta parar (0 = nunca)
    parameter SALTO  = 1            // la vecina de la unidad i es la i + SALTO
) (
    input  wire         clk,
    input  wire         rst,        // síncrono, activo a nivel alto
    output wire [W-1:0] firma,      // salida de la cadena XOR
    output wire         fin         // 1 = parada con la firma final
);
    reg  [31:0]    cuenta;
    wire           en = (CICLOS == 0) || (cuenta != CICLOS);
    wire [K*W-1:0] lv, xv;          // LFSR y cadena de todas las unidades

    always @(posedge clk)
        if (rst)     cuenta <= 0;
        else if (en) cuenta <= cuenta + 1'b1;

    genvar i;
    generate
        for (i = 0; i < K; i = i + 1) begin : u
            reg  [W-1:0] l, a, x;
            wire [W-1:0] vecina = lv[((i + SALTO) % K) * W +: W];
            wire [W-1:0] previa = (i == 0) ? {W{1'b0}} : xv[(i - 1) * W +: W];
            always @(posedge clk)
                if (rst) begin
                    l <= i + 1;     // semilla distinta y no nula
                    a <= 0;
                    x <= 0;
                end else if (en) begin
                    l <= (l >> 1) ^ (l[0] ? POLY : {W{1'b0}});
                    a <= a + (l ^ vecina);
                    x <= previa ^ a;
                end
            assign lv[i * W +: W] = l;
            assign xv[i * W +: W] = x;
        end
    endgenerate

    assign firma = xv[(K - 1) * W +: W];
    assign fin   = (CICLOS != 0) && (cuenta == CICLOS);
endmodule
