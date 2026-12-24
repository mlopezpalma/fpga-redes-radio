// 17-e8: media exponencial con K en una entrada (desplazador de barril en vez de cables)
module media_exp_k #(
    parameter W  = 16,
    parameter G  = 8,                    // guarda: hasta K = 7 sin perder resolución
    parameter KB = 3
) (
    input  wire                clk,
    input  wire                rst,
    input  wire signed [W-1:0] x,
    input  wire                x_val,
    input  wire [KB-1:0]       k,        // alfa = 2^-k, de 1 a 2^-(2^KB - 1)
    output reg  signed [W-1:0] y,
    output reg                 y_val
);
    reg  signed [W+G-1:0] acc;
    reg                   v1;
    wire signed [W+G:0]   dif = $signed({x, {G{1'b0}}}) - acc;
    wire signed [W+G-1:0] red = acc + (1 << (G - 1));

    always @(posedge clk) begin
        if (rst) begin
            acc   <= 0;
            v1    <= 1'b0;
            y_val <= 1'b0;
        end else begin
            if (x_val)
                acc <= acc + (dif >>> k);   // >>> con cantidad variable: un barril
            v1    <= x_val;
            y_val <= v1;
        end
        y <= red >>> G;
    end
endmodule
