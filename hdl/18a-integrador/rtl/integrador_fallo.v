// 18a-integrador, variante con un fallo a propósito (capítulo 18): -x en W bits
// Latencia 1: y es el propio acumulador. sat = 1 si la última suma se recortó.
// rst síncrono borra acc y sat. Las propiedades formales van al final (`ifdef FORMAL).
module integrador #(
    parameter W = 16,                    // bits de x, con signo
    parameter A = 20                     // bits del acumulador, A > W
) (
    input  wire                clk,
    input  wire                rst,
    input  wire signed [W-1:0] x,
    input  wire                x_val,
    input  wire                resta,    // 1: acc - x
    output reg  signed [A-1:0] y,
    output reg                 sat
);
    localparam signed [A+1:0] LIM = (1 <<< (A - 1)) - 1;
    // FALLO A PROPÓSITO: -x se calcula en W bits; con x = -2^(W-1) da otra vez -2^(W-1)
    wire signed [W-1:0] xn  = -x;
    wire signed [W:0]   xs  = resta ? xn : x;
    wire signed [A+1:0] s   = y + xs;    // la suma, sin desbordar, en A+2 bits

    always @(posedge clk) begin
        if (rst) begin
            y   <= 0;
            sat <= 1'b0;
        end else if (x_val) begin
            if (s > LIM) begin
                y   <= LIM[A-1:0];
                sat <= 1'b1;
            end else if (s < -LIM) begin
                y   <= -LIM[A-1:0];
                sat <= 1'b1;
            end else begin
                y   <= s[A-1:0];
                sat <= 1'b0;
            end
        end
    end

`ifdef FORMAL
    reg pasado = 1'b0;
    always @(posedge clk) pasado <= 1'b1;
    initial assume (rst);
    always @(*) if (pasado) begin        // tras el primer flanco, que es de reset
        // P1: el acumulador nunca sale de [-LIM, LIM]
        assert (y >= -LIM && y <= LIM);
        // P2: sat solo si y está en uno de los dos topes
        if (sat) assert (y == LIM || y == -LIM);
    end
    always @(posedge clk) if (pasado && !$past(rst) && $past(x_val)) begin
        // P3: sumar x >= 0 o restar x < 0 nunca baja y; lo contrario nunca lo sube
        if ($past(x[W-1]) == $past(resta)) assert (y >= $past(y));
        else                                assert (y <= $past(y));
    end
`endif
endmodule
