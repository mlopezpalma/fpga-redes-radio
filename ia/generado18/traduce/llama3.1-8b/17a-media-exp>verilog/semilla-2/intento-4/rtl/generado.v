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
            y_val <= 1'b0;
        end else begin
            if (x_val == 1'b1) begin
                // actualizar y·2^G
                acc <= {{K-1{1'b0}}, shift_right(x, K)} >> K;

                v1    <= x_val;
                y_val <= v1;
            end else begin
                // no hay cambio en la salida si x_val es falso
                v1    <= 1'b0;
                y_val <= 1'b0;
            end
        end

        // calcular y = (acc + 2^(G-1)) >> G
        signed [W+G-1:0] tmp_acc;
        if (x_val == 1'b1) begin
          tmp_acc = acc + {{G-1{1'b0}}, 2**(G-1)};
          y <= (tmp_acc >> G) [W-1:0];
        end else begin
          y <= (acc >> G) [W-1:0];
        end
    end
endmodule
