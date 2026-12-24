// Ejercicio 12.10: 12a-carga con la firma comprimida en un MISR (registro
// de firma de entradas múltiples): m <= paso_lfsr(m) ^ x de la última unidad.
// Dos errores iguales en ciclos distintos ya no se anulan.
module carga_misr #(
    parameter K      = 4,
    parameter W      = 16,
    parameter POLY   = 16'hB400,
    parameter CICLOS = 300
) (
    input  wire         clk,
    input  wire         rst,
    output reg  [W-1:0] firma,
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
            reg  [W-1:0] l, a, x;
            wire [W-1:0] vecina = lv[((i + 1) % K) * W +: W];
            wire [W-1:0] previa = (i == 0) ? {W{1'b0}} : xv[(i - 1) * W +: W];
            always @(posedge clk)
                if (rst) begin
                    l <= i + 1;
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

    always @(posedge clk)                  // el MISR
        if (rst)     firma <= 0;
        else if (en) firma <= (firma >> 1) ^ (firma[0] ? POLY : {W{1'b0}})
                              ^ xv[(K - 1) * W +: W];

    assign fin = (CICLOS != 0) && (cuenta == CICLOS);
endmodule
