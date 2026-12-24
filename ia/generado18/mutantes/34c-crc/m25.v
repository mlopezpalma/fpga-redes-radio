// CRC paralelo: D bits de mensaje por ciclo. La función `siguiente` describe D
// pasos del LFSR serie; la síntesis la reduce a la matriz de XOR s' = A^D s + B d.
// Por defecto, el CRC-32 de Ethernet (IEEE 802.3) y de zlib, un byte por ciclo.
module crc_paralelo #(
    parameter W = 32,                       // grado del polinomio
    parameter D = 8,                        // bits de mensaje por ciclo
    parameter [W-1:0] POLY = 32'h04C11DB7,  // G(x) sin el término x^W
    parameter [W-1:0] INIT = 32'hFFFFFFFF,
    parameter [W-1:0] XOROUT = 32'hFFFFFFFF,
    parameter REFLEJADO = 1,                // 1: el bit 0 de cada palabra va primero
    parameter [W-1:0] RESIDUO = 32'hDEBB20E3 // estado tras mensaje + CRC correctos
) (
    input  wire         clk,
    input  wire         rst,
    input  wire         inicio,     // primera palabra de un mensaje: parte de INIT
    input  wire [D-1:0] dato,
    input  wire         dato_val,
    output wire [W-1:0] crc,        // CRC de lo recibido hasta ahora
    output wire         residuo_ok  // el mensaje llegó con su CRC y sin errores
);
    function [W-1:0] refleja(input [W-1:0] v);
        integer i;
        begin
            for (i = 0; i < W; i = i + 1)
                refleja[i] = v[W-1-i];
        end
    endfunction

    localparam [W-1:0] POLY_R = refleja(POLY);

    // D pasos del LFSR serie; el bucle se desenrolla al sintetizar
    function [W-1:0] siguiente(input [W-1:0] s, input [D-1:0] d);
        integer i;
        reg fb;
        begin
            siguiente = s;
            for (i = 0; i < D; i = i + 1)
                if (!(REFLEJADO)) begin            // desplaza a la derecha
                    fb = siguiente[0] ^ d[i];
                    siguiente = (siguiente >> 1) ^ (fb ? POLY_R : {W{1'b0}});
                end else begin                  // desplaza a la izquierda
                    fb = siguiente[W-1] ^ d[D-1-i];
                    siguiente = (siguiente << 1) ^ (fb ? POLY : {W{1'b0}});
                end
        end
    endfunction

    reg  [W-1:0] estado;
    wire [W-1:0] base = inicio ? INIT : estado;

    always @(posedge clk)
        if (rst)
            estado <= INIT;
        else if (dato_val)
            estado <= siguiente(base, dato);
        else if (inicio)
            estado <= INIT;

    assign crc = estado ^ XOROUT;
    assign residuo_ok = (estado == RESIDUO);
endmodule
