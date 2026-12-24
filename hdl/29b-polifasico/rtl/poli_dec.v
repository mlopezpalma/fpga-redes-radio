// FIR polifásico diezmador por D (29b): K = N/D multiplicadores, uno por subfiltro.
// y[m] = sat(redondeo(sum_n c[n]·x[mD+D-1-n] / 2^FRAC)); latencia de 4 flancos.
module poli_dec #(
    parameter N    = 40,              // tomas (múltiplo de D)
    parameter D    = 2,               // factor de diezmado
    parameter WX   = 16,              // bits de la entrada
    parameter WC   = 18,              // bits de los coeficientes
    parameter FRAC = 17,              // bits fraccionarios de c (Q1.17)
    parameter WA   = 35,              // bits de las sumas (cota L1)
    parameter WO   = 16,              // bits de la salida
    parameter COEF = "poli_coef.hex"  // N líneas en hexadecimal
) (
    input  wire                 clk,
    input  wire                 rst,
    input  wire signed [WX-1:0] x,
    input  wire                 x_val,
    output reg  signed [WO-1:0] y,
    output reg                  y_val
);
    localparam K  = N / D;                     // tomas de cada subfiltro
    localparam WP = WX + WC;                   // bits de un producto
    localparam WF = (D > 1) ? $clog2(D) : 1;   // bits de la fase
    reg signed [WC-1:0] c [0:N-1];
    initial $readmemh(COEF, c);

    reg [WF-1:0] ph;                           // posición en el bloque de D
    reg signed [WX-1:0] xr;                    // etapa 1: muestra y su fase
    reg [WF-1:0] pr;
    reg f1, l1, v1, f2, l2, v2, v3;            // primera, última y validez
    reg [K*WP-1:0] p;                          // etapa 2: productos (DSP)
    reg [K*WA-1:0] a;                          // etapa 3: acumuladores
    reg [K*WA-1:0] t;                          // cadena transpuesta (t_1…t_K-1)
    reg signed [WA-1:0] ya;
    wire [K*WA-1:0] s;                         // suma del bloque, s_k

    always @(posedge clk) begin                // etapa 1
        xr <= x;
        pr <= D - 1 - ph;
        f1 <= (ph == 0);
        l1 <= (ph == D - 1);
        if (rst)        ph <= 0;
        else if (x_val) ph <= (ph == D - 1) ? 0 : ph + 1'b1;
    end

    genvar k;
    generate
        for (k = 0; k < K; k = k + 1) begin : g_sub
            // etapa 2: el subfiltro k multiplica por su coeficiente de esta fase
            always @(posedge clk) p[k*WP +: WP] <= xr * c[k*D + pr];
            // etapa 3: acumula el bloque y, al acabarlo, lo pasa a la cadena
            wire signed [WA-1:0] pk = $signed(p[k*WP +: WP]);
            wire signed [WA-1:0] ak = f2 ? 0 : a[k*WA +: WA];
            assign s[k*WA +: WA] = ak + pk;
            always @(posedge clk) if (v2) a[k*WA +: WA] <= s[k*WA +: WA];
            if (k > 0) begin : g_t
                wire [WA-1:0] sig;
                if (k == K - 1) begin : g_ult
                    assign sig = 0;
                end else begin : g_med
                    assign sig = t[(k+1)*WA +: WA];
                end
                always @(posedge clk)
                    if (rst)            t[k*WA +: WA] <= 0;
                    else if (v2 && l2)  t[k*WA +: WA] <= s[k*WA +: WA] + sig;
            end
        end
    endgenerate

    wire signed [WA-1:0] t1 = (K > 1) ? t[WA*(K>1) +: WA] : 0;
    always @(posedge clk) if (v2 && l2) ya <= $signed(s[WA-1:0]) + t1;

    // etapa 4: redondeo al más cercano y saturación a WO bits
    wire signed [WA:0] rnd = 1 <<< (FRAC - 1);
    wire signed [WA:0] r   = ($signed({ya[WA-1], ya}) + rnd) >>> FRAC;
    localparam signed [WA:0] YMAX = (1 <<< (WO - 1)) - 1;
    localparam signed [WA:0] YMIN = -(1 <<< (WO - 1));

    always @(posedge clk) begin
        f2 <= f1;
        l2 <= l1;
        if (rst) {v1, v2, v3, y_val} <= 4'b0;
        else     {v1, v2, v3, y_val} <= {x_val, v1, v2 & l2, v3};
        if (v3)
            y <= (r > YMAX) ? YMAX[WO-1:0] :
                 (r < YMIN) ? YMIN[WO-1:0] : r[WO-1:0];
    end
endmodule
