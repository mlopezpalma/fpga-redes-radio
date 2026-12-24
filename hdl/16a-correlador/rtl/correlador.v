// 16a-correlador: correlación por bloques y = Σ c[k]·x[k], k = 0..N-1.
// Una muestra por ciclo (val), coeficientes en una ROM síncrona (BRAM),
// un producto por ciclo (DSP) y un acumulador; «listo» marca cada bloque.
module correlador #(
    parameter LN = 6,                  // N = 2^LN muestras por bloque
    parameter B  = 8,                  // bits de x y de los coeficientes
    parameter W  = 2 * B + LN          // bits del acumulador
) (
    input  wire                clk,
    input  wire                rst,
    input  wire                val,    // x es válida en este ciclo
    input  wire signed [B-1:0] x,
    output reg  signed [W-1:0] y,      // suma del bloque, válida con listo
    output reg                 listo
);
    localparam N = 1 << LN;
    reg signed [B-1:0] rom [0:N-1];
    initial $readmemh("coef.hex", rom);

    // etapa 1: índice, lectura síncrona de la ROM y registro de x
    reg [LN-1:0]        k;
    reg signed [B-1:0]  c1, x1;
    reg                 v1, u1;
    always @(posedge clk) begin
        if (val) begin
            c1 <= rom[k];
            x1 <= x;
        end
        if (rst) begin
            k  <= 0;
            v1 <= 1'b0;
        end else begin
            v1 <= val;
            if (val) begin
                u1 <= (k == N - 1);    // última muestra del bloque
                k  <= k + 1'b1;        // da la vuelta sola en LN bits
            end
        end
    end

    // etapa 2: el producto, con su registro (un DSP)
    reg signed [2*B-1:0] p2;
    reg                  v2, u2;
    always @(posedge clk) begin
        p2 <= c1 * x1;
        if (rst) begin
            v2 <= 1'b0;
            u2 <= 1'b0;
        end else begin
            v2 <= v1;
            u2 <= v1 & u1;
        end
    end

    // etapa 3: acumulador; el primer producto de cada bloque lo reinicia
    reg prim;
    wire signed [W-1:0] p_ext = p2;    // extensión de signo a W bits
    always @(posedge clk) begin
        if (rst) begin
            prim  <= 1'b1;
            listo <= 1'b0;
            y     <= 0;
        end else begin
            listo <= v2 & u2;
            if (v2) begin
                y    <= prim ? p_ext : y + p_ext;
                prim <= u2;
            end
        end
    end
endmodule
