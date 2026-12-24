module media_exp (
    input  clk,
    input  rst,
    input  [W-1:0] x,         // W = 16 por defecto
    input  x_val,
    output reg signed [W-1:0] y,  // salida en valor absoluto
    output reg y_val             // indica si la salida es positiva o negativa
);
    parameter K = 4;               // G = 4 por defecto
    localparam W_G = W + K;        // anchos para cálculos intermedios

    reg signed [W+G-1:0] acc;     // y·2^G
    wire v1;

    initial begin
        $readmemh("media_exp.hex", mem);
    end

    always @(posedge clk) begin
        if (rst == 1'b1) begin
            acc   <= {W+G{1'b0}};
            v1    <= 1'b0;
            y_val <= 1'b0;
        end else begin
            if (x_val == 1'b1) begin
                // dif = x·2^K - acc
                signed [W_G:0] dif;
                dif = {acc[W_G-1+:W], W{1'b0}} + {K{1'b0}, x};
                // red = acc + 2^(G-1)
                signed [W+G-1:0] red;
                red = acc + {{G-1{1'b0}}, 2**(G-1)};
                // actualizar y·2^G
                acc <= (acc + {K{1'b0}, shift_right(x, K)}) >> K;

                v1    <= x_val;
                y_val <= v1;
            end else begin
                // no hay cambio en la salida si x_val es falso
                v1    <= 1'b0;
                y_val <= 1'b0;
            end
        end

        // calcular y = red >> G
        signed [W+G-1:0] tmp_red;
        tmp_red = red;
        y <= (tmp_red >> G) [W-1:0];
    end
endmodule
