// Ejercicio 32.9: el Viterbi de 37b con K = 5 (generadores 23 y 35, octal).
// PEN = 4*2*7 + 1 = 57 y la dispersión máxima, 57 + 5*14 = 127 < 2^7: W = 8.
module viterbi_k5 (
    input  wire       clk,
    input  wire       rst,
    input  wire       inicio,
    input  wire       val_ent,
    input  wire [2:0] r0,
    input  wire [2:0] r1,
    input  wire       fin,
    output wire       val_sal,
    output wire       bit_sal,
    output wire [7:0] pos_sal,
    output wire       ocupado
);
    viterbi #(.K(5), .G0(5'o23), .G1(5'o35), .Q(3), .W(8), .A(8), .PEN(57)) u (
        .clk(clk), .rst(rst), .inicio(inicio), .val_ent(val_ent), .r0(r0), .r1(r1),
        .fin(fin), .val_sal(val_sal), .bit_sal(bit_sal), .pos_sal(pos_sal), .ocupado(ocupado));
endmodule
