// Ejercicio 21.9: FIR en forma sistólica (sin simetría). Todo avanza
// con x_val: la entrada baja por dos registros por toma y la suma, por uno.
// Tras la muestra t sale y[t - N - 2]: latencia de N + 2 muestras.
module fir_sis #(
    parameter N    = 21,
    parameter WX   = 16,
    parameter WC   = 18,
    parameter FRAC = 17,
    parameter WA   = 34,
    parameter WO   = 16,
    parameter COEF = "fir_coef.hex"
) (
    input  wire                 clk,
    input  wire                 rst,
    input  wire signed [WX-1:0] x,
    input  wire                 x_val,
    output reg  signed [WO-1:0] y,
    output reg                  y_val
);
    localparam WP = WX + WC;
    reg signed [WC-1:0] c [0:N-1];
    initial $readmemh(COEF, c);

    reg [2*N*WX-1:0] xd;            // cadena de la entrada
    reg [N*WP-1:0]   p;             // productos
    reg [N*WA-1:0]   a;             // sumas que bajan por la cadena
    reg [7:0]        cnt;           // muestras aceptadas (hasta N + 2)

    always @(posedge clk)
        if (rst)        xd <= 0;
        else if (x_val) xd <= {xd[(2*N-1)*WX-1:0], x};

    genvar k;
    generate
        for (k = 0; k < N; k = k + 1) begin : g_toma
            wire signed [WX-1:0] xk = xd[2*k*WX +: WX];
            wire signed [WA-1:0] pk = $signed(p[k*WP +: WP]);
            always @(posedge clk)
                if (x_val) p[k*WP +: WP] <= xk * c[k];
            if (k == 0) begin : g_0
                always @(posedge clk)
                    if (x_val) a[WA-1:0] <= pk;
            end else begin : g_k
                always @(posedge clk)
                    if (x_val) a[k*WA +: WA] <= a[(k-1)*WA +: WA] + pk;
            end
        end
    endgenerate

    wire signed [WA:0] sn  = $signed(a[N*WA-1 -: WA]);
    wire signed [WA:0] rnd = 1 <<< (FRAC - 1);
    wire signed [WA:0] r   = (sn + rnd) >>> FRAC;
    localparam signed [WA:0] YMAX = (1 <<< (WO - 1)) - 1;
    localparam signed [WA:0] YMIN = -(1 <<< (WO - 1));

    always @(posedge clk) begin
        if (rst) begin
            cnt <= 0;
            y_val <= 1'b0;
        end else begin
            if (x_val && cnt < N + 2) cnt <= cnt + 1;
            y_val <= x_val && cnt >= N + 2;
        end
        if (x_val)
            y <= (r > YMAX) ? YMAX[WO-1:0] :
                 (r < YMIN) ? YMIN[WO-1:0] : r[WO-1:0];
    end
endmodule
