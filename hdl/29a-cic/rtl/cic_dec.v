// CIC diezmador (29a): N integradores, diezmado por R y N peines de retardo M.
// Registros de B = WIN + N·clog2(R·M) bits (Hogenauer); salen los WOUT altos.
module cic_dec #(
    parameter R    = 16,      // factor de diezmado
    parameter N    = 4,       // etapas (integradores y peines)
    parameter M    = 1,       // retardo diferencial de los peines
    parameter WIN  = 16,      // bits de la entrada
    parameter WOUT = 16       // bits de la salida
) (
    input  wire                   clk,
    input  wire                   rst,
    input  wire signed [WIN-1:0]  x,
    input  wire                   x_val,
    output reg  signed [WOUT-1:0] y,
    output reg                    y_val
);
    localparam B  = WIN + N * $clog2(R * M);   // crecimiento de bits
    localparam WR = (R > 1) ? $clog2(R) : 1;   // bits del contador
    reg  [N*B-1:0] ig;                         // integradores
    reg  [N*B-1:0] cp;                         // salidas de los peines
    reg  [N*M*B-1:0] dl;                       // retardos de los peines
    reg  [N:0]     s;                          // s[k]: entra una muestra al peine k
    reg  [WR-1:0]  cnt;                        // posición en el bloque de R
    wire signed [B-1:0] xe = x;                // extensión de signo

    // integradores a la tasa de entrada: ig_j <= ig_j + ig_(j-1)
    genvar j, k;
    generate
        for (j = 0; j < N; j = j + 1) begin : g_int
            wire [B-1:0] ent;
            if (j == 0) begin : g_x
                assign ent = xe;
            end else begin : g_i
                assign ent = ig[(j-1)*B +: B];
            end
            always @(posedge clk)
                if (rst)        ig[j*B +: B] <= 0;
                else if (x_val) ig[j*B +: B] <= ig[j*B +: B] + ent;
        end
    endgenerate

    // diezmado: una muestra de cada R entradas válidas
    always @(posedge clk)
        if (rst) begin
            cnt  <= 0;
            s[0] <= 1'b0;
        end else begin
            s[0] <= x_val && (cnt == R - 1);
            if (x_val) cnt <= (cnt == R - 1) ? 0 : cnt + 1'b1;
        end

    // peines a la tasa de salida: c_k <= u_k - u_k retrasada M muestras
    generate
        for (k = 0; k < N; k = k + 1) begin : g_peine
            wire [B-1:0] u;
            if (k == 0) begin : g_u0
                assign u = ig[(N-1)*B +: B];
            end else begin : g_uk
                assign u = cp[(k-1)*B +: B];
            end
            wire [M*B-1:0] d = dl[k*M*B +: M*B];
            always @(posedge clk)
                if (rst) begin
                    dl[k*M*B +: M*B] <= 0;
                    s[k+1] <= 1'b0;
                end else begin
                    s[k+1] <= s[k];
                    if (s[k]) begin
                        cp[k*B +: B]     <= u - d[(M-1)*B +: B];
                        dl[k*M*B +: M*B] <= {d, u};   // entra u, sale la vieja
                    end
                end
        end
    endgenerate

    // salida: los WOUT bits altos del último peine
    always @(posedge clk) begin
        y_val <= rst ? 1'b0 : s[N];
        if (s[N]) y <= cp[(N-1)*B + B - WOUT +: WOUT];
    end
endmodule
