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

    // Leer los coeficientes desde el archivo hex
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
            end else begin
                // Acumular el producto y reiniciar k
                accu <= accu + p2;
                k <= 0;
                listo <= 3; // Esperar hasta el tercer flanco para que listo valga 1
            end
        end else if (k == N-1 && val) begin
            // Calcular la suma y esperar hasta el segundo flanco para que listo valga 1
            y <= accu;
            listo <= 2;
        end else begin
            listo <= listo;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            p2 <= 0;
        end else if (k < N-1 && val) begin
            // Leer el coeficiente y calcular el producto
            p2 <= c[k] * x;
        end
    end

endmodule
