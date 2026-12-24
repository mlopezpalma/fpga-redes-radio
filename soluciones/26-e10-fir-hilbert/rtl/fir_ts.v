// Ejercicio 21.10: el FIR de 26a con coeficientes antisimétricos,
// c[k] = -c[N-1-k] (SIMETRICO = -1): la mitad alta resta el producto.
module fir_ts #(
    parameter N         = 31,              // tomas
    parameter WX        = 16,              // bits de la entrada
    parameter WC        = 18,              // bits de los coeficientes
    parameter FRAC      = 17,              // bits fraccionarios de c (Q1.17)
    parameter WA        = 35,              // bits de las sumas (cota L1)
    parameter WO        = 16,              // bits de la salida
    parameter SIMETRICO = -1,              // 1 simétrico, -1 antisimétrico
    parameter COEF      = "fir_coef.hex"   // N líneas en hexadecimal
) (
    input  wire                 clk,
    input  wire                 rst,
    input  wire signed [WX-1:0] x,
    input  wire                 x_val,
    output reg  signed [WO-1:0] y,
    output reg                  y_val
);
    localparam M  = SIMETRICO != 0 ? (N + 1) / 2 : N;   // productos distintos
    localparam WP = WX + WC;                       // bits de un producto
    reg signed [WC-1:0] c [0:N-1];
    initial $readmemh(COEF, c);

    reg signed [WX-1:0] xr;          // etapa 1: entrada, llega a todos
    reg [M*WP-1:0] p;                // etapa 2: productos (DSP)
    reg [N*WA-1:0] s;                // etapa 3: sumas parciales
    reg v1, v2, v3;                  // validez de cada etapa

    genvar k;
    generate
        for (k = 0; k < M; k = k + 1) begin : g_mul
            always @(posedge clk) p[k*WP +: WP] <= xr * c[k];
        end
        for (k = 0; k < N; k = k + 1) begin : g_suma
            localparam J = (k < M) ? k : N - 1 - k;   // producto compartido
            wire signed [WA-1:0] pk = $signed(p[J*WP +: WP]);
            wire signed [WA-1:0] sig;                // suma que llega
            if (k == N - 1) begin : g_ult
                assign sig = 0;
            end else begin : g_med
                assign sig = s[(k+1)*WA +: WA];
            end
            always @(posedge clk)
                if (rst)     s[k*WA +: WA] <= 0;
                else if (v2) s[k*WA +: WA] <= (SIMETRICO < 0 && k >= M) ?
                                              sig - pk : sig + pk;
        end
    endgenerate

    // etapa 4: redondeo al más cercano y saturación a WO bits
    wire signed [WA:0] s0  = $signed(s[WA-1:0]);
    wire signed [WA:0] rnd = 1 <<< (FRAC - 1);
    wire signed [WA:0] r   = (s0 + rnd) >>> FRAC;
    localparam signed [WA:0] YMAX = (1 <<< (WO - 1)) - 1;
    localparam signed [WA:0] YMIN = -(1 <<< (WO - 1));

    always @(posedge clk) begin
        xr <= x;
        if (rst) {v1, v2, v3, y_val} <= 4'b0;
        else     {v1, v2, v3, y_val} <= {x_val, v1, v2, v3};
        if (v3)
            y <= (r > YMAX) ? YMAX[WO-1:0] :
                 (r < YMIN) ? YMIN[WO-1:0] : r[WO-1:0];
    end
endmodule
