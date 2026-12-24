// CIC interpolador (ejercicio 24.10): N peines, relleno con ceros por R y N integradores.
// Cada x_val da R salidas seguidas con y_val; x_val debe llegar como mucho una vez cada R ciclos.
module cic_int #(
    parameter R    = 8,
    parameter N    = 3,
    parameter M    = 1,
    parameter WIN  = 16,
    parameter WOUT = 16
) (
    input  wire                   clk,
    input  wire                   rst,
    input  wire signed [WIN-1:0]  x,
    input  wire                   x_val,
    output wire signed [WOUT-1:0] y,
    output reg                    y_val
);
    localparam B  = WIN + N * $clog2(R * M);
    localparam SH = N * $clog2(R * M) - $clog2(R);   // ganancia (RM)^N/R = 2^SH
    localparam WR = (R > 1) ? $clog2(R) : 1;
    reg  [N*B-1:0]   cp;                // peines
    reg  [N*M*B-1:0] dl;
    reg  [N:0]       s;
    reg  [N*B-1:0]   ig;                // integradores
    reg  [B-1:0]     ui;                // entrada de los integradores: el peine o cero
    reg              a;                 // ráfaga de R muestras en curso
    reg  [WR-1:0]    cnt;
    wire signed [B-1:0] xe = x;

    always @(posedge clk) s[0] <= rst ? 1'b0 : x_val;
    always @(posedge clk) if (x_val) cp[0 +: B] <= xe;   // registro de entrada

    genvar j, k;
    generate
        for (k = 0; k < N; k = k + 1) begin : g_peine
            wire [B-1:0] u = cp[k*B +: B];
            wire [M*B-1:0] d = dl[k*M*B +: M*B];
            wire [B-1:0] r = u - d[(M-1)*B +: B];
            always @(posedge clk)
                if (rst) begin
                    dl[k*M*B +: M*B] <= 0;
                    s[k+1] <= 1'b0;
                end else begin
                    s[k+1] <= s[k];
                    if (s[k]) dl[k*M*B +: M*B] <= {d, u};
                end
            if (k < N - 1) begin : g_sig
                always @(posedge clk) if (s[k]) cp[(k+1)*B +: B] <= r;
            end else begin : g_fin
                // relleno con ceros: el primer ciclo de la ráfaga entra el peine, los R-1 siguientes, cero
                always @(posedge clk)
                    if (rst) a <= 1'b0;
                    else if (s[k]) begin
                        ui  <= r;
                        a   <= 1'b1;
                        cnt <= 0;
                    end else if (a) begin
                        ui  <= 0;
                        cnt <= cnt + 1'b1;
                        if (cnt == R - 1) a <= 1'b0;
                    end
            end
        end
        for (j = 0; j < N; j = j + 1) begin : g_int
            wire [B-1:0] ent;
            if (j == 0) begin : g_u
                assign ent = ui;
            end else begin : g_i
                assign ent = ig[(j-1)*B +: B];
            end
            always @(posedge clk)
                if (rst)    ig[j*B +: B] <= 0;
                else if (a) ig[j*B +: B] <= ig[j*B +: B] + ent;
        end
    endgenerate

    always @(posedge clk) y_val <= rst ? 1'b0 : a;
    assign y = ig[(N-1)*B + SH +: WOUT];
endmodule
