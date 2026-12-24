// Solución 8 (capítulo 16): 16a con un detector de umbral. det se registra
// en el mismo flanco que listo y vale 1 si la suma del bloque supera UMBRAL.
module correlador_umbral #(
    parameter LN = 6,
    parameter B  = 8,
    parameter W  = 2 * B + LN,
    parameter signed [W-1:0] UMBRAL = 259416   // Σc²/2 del chirp de modelo.py
) (
    input  wire                clk,
    input  wire                rst,
    input  wire                val,
    input  wire signed [B-1:0] x,
    output reg  signed [W-1:0] y,
    output reg                 listo,
    output reg                 det
);
    localparam N = 1 << LN;
    reg signed [B-1:0] rom [0:N-1];
    initial $readmemh("coef.hex", rom);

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
                u1 <= (k == N - 1);
                k  <= k + 1'b1;
            end
        end
    end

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

    reg prim;
    wire signed [W-1:0] p_ext = p2;
    wire signed [W-1:0] suma  = prim ? p_ext : y + p_ext;
    always @(posedge clk) begin
        if (rst) begin
            prim  <= 1'b1;
            listo <= 1'b0;
            det   <= 1'b0;
            y     <= 0;
        end else begin
            listo <= v2 & u2;
            if (v2) begin
                y    <= suma;
                prim <= u2;
                if (u2)
                    det <= (suma > UMBRAL);   // se actualiza con cada bloque
            end
        end
    end
endmodule
