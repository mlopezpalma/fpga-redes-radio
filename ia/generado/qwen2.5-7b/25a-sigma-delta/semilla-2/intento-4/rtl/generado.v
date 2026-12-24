module sigma_delta #(parameter W=16, parameter ORDEN=2, parameter G=5) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] x,
    output reg y
);
    localparam bi = W + G;
    reg [bi-1:0] w1, w2;
    reg s;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            w1 <= 0;
            w2 <= 0;
            s <= 0; // Inicializar la variable s
        end else begin
            s <= w2 ? 0 : ~0;
            y <= s;
            v <= s ? -2**(W-1) : 2**(W-1);

            if (ORDEN == 2) begin
                w1 <= w1 + x - v;
                w2 <= w2 + w1 - 2*v;
            end else begin
                w1 <= w1 + x - v;
            end
        end
    end

endmodule
