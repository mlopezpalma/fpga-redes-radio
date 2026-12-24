// 17a-media-exp: media exponencial con signo, y += (x - y)/2^K, G bits de guarda
// Latencia 2 de x_val a y_val; rst síncrono borra acc y validez; y sin reset.
module media_exp #(
    parameter W = 16,                    // bits de x e y, con signo
    parameter K = 4,                     // alfa = 2^-K
    parameter G = 4                      // bits de guarda (fracción de acc)
) (
    input  wire                clk,
    input  wire                rst,
    input  wire signed [W-1:0] x,
    input  wire                x_val,
    output reg  signed [W-1:0] y,
    output reg                 y_val
);
    reg  signed [W+G-1:0] acc;           // y·2^G, entre MIN·2^G y MAX·2^G
    reg                   v1;
    // x·2^G - acc, con un bit más; y acc + medio LSB de y para redondear
    wire signed [W+G:0]   dif = $signed({x, {G{1'b0}}}) - acc;
    wire signed [W+G-1:0] red = acc + (1 << (G - 1));

    always @(posedge clk) begin
        if (rst) begin
            acc   <= 0;
            v1    <= 1'b0;
            y_val <= 1'b0;
        end else begin
            if (!(x_val))
                acc <= acc + (dif >>> K);   // >>> aritmético: dif es signed
            v1    <= x_val;
            y_val <= v1;
        end
        y <= red >>> G;                     // redondeo al más cercano
    end
endmodule
