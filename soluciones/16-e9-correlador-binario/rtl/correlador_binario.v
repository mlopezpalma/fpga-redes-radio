// Solución 9 (capítulo 16): correlador con coeficientes ±1. El producto
// es un cambio de signo (un sumador), sin DSP; la ROM es de 1 bit.
module correlador_binario #(
    parameter LN = 6,
    parameter B  = 8,
    parameter W  = B + LN + 1
) (
    input  wire                clk,
    input  wire                rst,
    input  wire                val,
    input  wire signed [B-1:0] x,
    output reg  signed [W-1:0] y,
    output reg                 listo
);
    localparam N = 1 << LN;
    reg rom [0:N-1];                    // 1 = coeficiente −1
    initial $readmemh("signo.hex", rom);

    reg [LN-1:0]        k;
    reg                 s1;
    reg signed [B-1:0]  x1;
    reg                 v1, u1;
    always @(posedge clk) begin
        if (val) begin
            s1 <= rom[k];
            x1 <= x;
        end
        if (rst) begin
            k  <= 0;
            v1 <= 1'b0;
        end else begin
            v1 <= val;
            if (val) begin
                u1 <= (k == N - 1);
                k  <= k + 1'b1;
            end
        end
    end

    // etapa 2: ±x con B + 1 bits (−(−128) = 128 no cabe en 8)
    reg signed [B:0] p2;
    reg              v2, u2;
    always @(posedge clk) begin
        p2 <= s1 ? -{x1[B-1], x1} : {x1[B-1], x1};
        if (rst) begin
            v2 <= 1'b0;
            u2 <= 1'b0;
        end else begin
            v2 <= v1;
            u2 <= v1 & u1;
        end
    end

    reg prim;
    wire signed [W-1:0] p_ext = p2;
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
