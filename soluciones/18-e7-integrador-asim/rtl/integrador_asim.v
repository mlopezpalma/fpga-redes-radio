// 18.7: integrador con saturación asimétrica, a todo el rango de A bits:
// y <- sat(y ± x) en [-2^(A-1), 2^(A-1) - 1]. Latencia 1; rst síncrono.
module integrador_asim #(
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
    localparam signed [A+1:0] MAXV = (1 <<< (A - 1)) - 1;
    localparam signed [A+1:0] MINV = -(1 <<< (A - 1));
    wire signed [W:0]   xs = resta ? -$signed({x[W-1], x}) : $signed({x[W-1], x});
    wire signed [A+1:0] s  = y + xs;

    always @(posedge clk) begin
        if (rst) begin
            y   <= 0;
            sat <= 1'b0;
        end else if (x_val) begin
            if (s > MAXV) begin
                y   <= MAXV[A-1:0];
                sat <= 1'b1;
            end else if (s < MINV) begin
                y   <= MINV[A-1:0];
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
    always @(*) if (pasado) begin
        // P2: sat solo si y está en un tope (P1 se cumple por el ancho de y)
        if (sat) assert (y == MAXV[A-1:0] || y == MINV[A-1:0]);
    end
    always @(posedge clk) if (pasado && !$past(rst) && $past(x_val)) begin
        // P3: sumar x >= 0 o restar x < 0 nunca baja y; lo contrario nunca lo sube
        if ($past(x[W-1]) == $past(resta)) assert (y >= $past(y));
        else                                assert (y <= $past(y));
    end
`endif
endmodule
