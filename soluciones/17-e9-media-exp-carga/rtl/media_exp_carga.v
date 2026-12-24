// 17-e9: media exponencial con carga inicial: la primera muestra entra entera
module media_exp_carga #(
    parameter W = 16,
    parameter K = 4,
    parameter G = 4
) (
    input  wire                clk,
    input  wire                rst,
    input  wire signed [W-1:0] x,
    input  wire                x_val,
    input  wire                carga,    // con x_val: acc <- x·2^G
    output reg  signed [W-1:0] y,
    output reg                 y_val
);
    reg  signed [W+G-1:0] acc;
    reg                   v1;
    wire signed [W+G-1:0] xg  = $signed({x, {G{1'b0}}});
    wire signed [W+G:0]   dif = xg - acc;
    wire signed [W+G-1:0] red = acc + (1 << (G - 1));

    always @(posedge clk) begin
        if (rst) begin
            acc   <= 0;
            v1    <= 1'b0;
            y_val <= 1'b0;
        end else begin
            if (x_val)
                acc <= carga ? xg : acc + (dif >>> K);   // un multiplexor más
            v1    <= x_val;
            y_val <= v1;
        end
        y <= red >>> G;
    end
endmodule
