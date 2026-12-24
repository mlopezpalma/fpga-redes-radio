module correlador(
    input  clk,
    input  rst,
    input  [B-1:0] val,
    input  signed [B-1:0] x,
    output reg signed [(W-1):0] y,
    output reg listo
);

parameter LN = 6;
parameter B = 8;
parameter W = 2*B + LN;

parameter N = 64; // tamaño del bloque

reg [(LN-1):0] k; // índice del bloque actual

// ROM de coeficientes (c[k])
reg [B-1:0] mem_c [N-1:0];

initial begin
    for (int i=0; i<N; i++) begin
        $readmemh("coef.hex", mem_c[i]);
    end
end

always @(posedge clk) begin
    if (rst) begin
        k <= 0;
        y <= 0;
        listo <= 0;
    end else begin
        // etapa 1: registro de x[k] y lectura de c[k]
        if (val && k < N-1) begin
            k <= k + 1;
            y <= {y, x * mem_c[k]};
        end
        // etapa 2: producto registrado
        else if ((k == N-1) && val) begin
            listo <= 1;
        end else if (~listo && (k != N-1)) begin
            listo <= 0;
        end
    end
end

// reducir el acumulador a W bits al final de cada bloque
always @(posedge clk) begin
    if ((k == N-1) && val) begin
        y <= {y[W-1:LN], y[LN-1:0]};
    end
end

endmodule
