// Decisor 16-QAM (solución del ejercicio 41.10), detrás del filtro adaptado de 46b.
// Por eje: bit alto = signo; bit bajo = 1 si |z| < umbral (los niveles ±1),
// el inverso del Gray 00 → +3, 01 → +1, 11 → −1, 10 → −3. umbral = 2·Z1.
module decisor_qam16 (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] zi,
    input  wire signed [15:0] zq,
    input  wire               z_val,
    input  wire        [15:0] umbral,    // sin signo
    output reg         [3:0]  d,
    output reg                d_val
);
    reg signed [15:0] ri, rq;
    reg        [15:0] u;
    reg               v;

    // |z| < u sin calcular |z| en 16 bits (−32 768 no tiene opuesto): 17 bits
    function interior(input signed [15:0] z, input [15:0] u);
        reg signed [16:0] a;
        begin
            a = z[15] ? -$signed({z[15], z}) : $signed({z[15], z});
            interior = a < $signed({1'b0, u});
        end
    endfunction

    always @(posedge clk) begin
        ri <= zi;                        // entradas registradas
        rq <= zq;
        u  <= umbral;
        v  <= ~rst & z_val;
        d_val <= ~rst & v;
        if (v)
            d <= {ri[15], interior(ri, u), rq[15], interior(rq, u)};
    end
endmodule
