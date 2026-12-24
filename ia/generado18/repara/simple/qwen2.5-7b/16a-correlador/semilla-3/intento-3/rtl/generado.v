module correlador #(parameter LN=6, parameter B=8, parameter W=2*B+LN) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire [B-1:0] x,
    output reg [W-1:0] y,
    output reg listo
);
    localparam N = 2**LN;
    reg [LN-1:0] k;
    reg [B-1:0] c[N-1:0];
    reg [B-1:0] p2;
    reg [W-1:0] accu;

    initial begin
        $readmemh("coef.hex", c);
    end

    always @(posedge clk) begin
        if (rst) begin
            k <= 0;
            accu <= 0;
            listo <= 0;
        end else if (val) begin
            if (k < N-1) begin
                p2 <= c[k] * x;
                k <= k + 1;
                listo <= 0; // Indicamos que estamos en el proceso de cálculo
            end else begin
                accu <= accu + p2;
                k <= 0;
                listo <= 3; // Indicamos la finalización del bloque
            end
        end else if (k == N-1 && val) begin
            y <= accu;
            listo <= 4; // Indicamos que se ha completado la suma
        end else begin
            listo <= listo;
        end
    end
endmodule
