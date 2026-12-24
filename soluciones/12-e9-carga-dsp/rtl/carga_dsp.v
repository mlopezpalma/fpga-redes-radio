// Ejercicio 12.9: carga que llena también los DSP. Cada unidad multiplica
// su LFSR por el de la vecina y acumula el producto en 32 bits; la cadena XOR
// lleva la mitad alta del acumulador. Mismos puertos que 12a-carga.
module carga_dsp #(
    parameter K      = 4,
    parameter W      = 16,
    parameter POLY   = 16'hB400,
    parameter CICLOS = 300
) (
    input  wire         clk,
    input  wire         rst,
    output wire [W-1:0] firma,
    output wire         fin
);
    reg  [31:0]    cuenta;
    wire           en = (CICLOS == 0) || (cuenta != CICLOS);
    wire [K*W-1:0] lv, xv;

    always @(posedge clk)
        if (rst)     cuenta <= 0;
        else if (en) cuenta <= cuenta + 1'b1;

    genvar i;
    generate
        for (i = 0; i < K; i = i + 1) begin : u
            reg  [W-1:0]   l, x;
            reg  [2*W-1:0] a;                    // acumulador del producto
            wire [W-1:0]   vecina = lv[((i + 1) % K) * W +: W];
            wire [W-1:0]   previa = (i == 0) ? {W{1'b0}} : xv[(i - 1) * W +: W];
            always @(posedge clk)
                if (rst) begin
                    l <= i + 1;
                    a <= 0;
                    x <= 0;
                end else if (en) begin
                    l <= (l >> 1) ^ (l[0] ? POLY : {W{1'b0}});
                    a <= a + l * vecina;         // un DSP de 16 x 16 por unidad
                    x <= previa ^ a[2*W-1:W];
                end
            assign lv[i * W +: W] = l;
            assign xv[i * W +: W] = x;
        end
    endgenerate

    assign firma = xv[(K - 1) * W +: W];
    assign fin   = (CICLOS != 0) && (cuenta == CICLOS);
endmodule
