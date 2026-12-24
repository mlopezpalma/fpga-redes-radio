// CIC diezmador con poda de Hogenauer (ejercicio 24.9): R = 16, N = 4, M = 1, 16 → 16 bits.
// Cada etapa descarta los PODA_j bits bajos de su entrada; la síntesis quita los biestables que quedan a cero.
module cic_poda #(
    parameter R    = 16,
    parameter N    = 4,
    parameter M    = 1,
    parameter WIN  = 16,
    parameter WOUT = 16,
    // bits descartados: integradores 1-4, peines 1-4 y salida (modelo.PODA), 8 bits cada uno
    parameter [8*9-1:0] PODA = {8'd16, 8'd14, 8'd13, 8'd12, 8'd11, 8'd10, 8'd7, 8'd4, 8'd1}
) (
    input  wire                   clk,
    input  wire                   rst,
    input  wire signed [WIN-1:0]  x,
    input  wire                   x_val,
    output reg  signed [WOUT-1:0] y,
    output reg                    y_val
);
    localparam B  = WIN + N * $clog2(R * M);
    localparam WR = (R > 1) ? $clog2(R) : 1;
    reg  [N*B-1:0]   ig;
    reg  [N*B-1:0]   cp;
    reg  [N*M*B-1:0] dl;
    reg  [N:0]       s;
    reg  [WR-1:0]    cnt;
    wire signed [B-1:0] xe = x;

    genvar j, k;
    generate
        for (j = 0; j < N; j = j + 1) begin : g_int
            localparam [B-1:0] MK = {B{1'b1}} << PODA[8*j +: 8];   // máscara de la etapa
            wire [B-1:0] ent;
            if (j == 0) begin : g_x
                assign ent = xe & MK;
            end else begin : g_i
                assign ent = ig[(j-1)*B +: B] & MK;
            end
            always @(posedge clk)
                if (rst)        ig[j*B +: B] <= 0;
                else if (x_val) ig[j*B +: B] <= ig[j*B +: B] + ent;
        end
    endgenerate

    always @(posedge clk)
        if (rst) begin
            cnt  <= 0;
            s[0] <= 1'b0;
        end else begin
            s[0] <= x_val && (cnt == R - 1);
            if (x_val) cnt <= (cnt == R - 1) ? 0 : cnt + 1'b1;
        end

    generate
        for (k = 0; k < N; k = k + 1) begin : g_peine
            localparam [B-1:0] MK = {B{1'b1}} << PODA[8*(N+k) +: 8];
            wire [B-1:0] u;
            if (k == 0) begin : g_u0
                assign u = ig[(N-1)*B +: B] & MK;
            end else begin : g_uk
                assign u = cp[(k-1)*B +: B] & MK;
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
                        dl[k*M*B +: M*B] <= {d, u};
                    end
                end
        end
    endgenerate

    always @(posedge clk) begin
        y_val <= rst ? 1'b0 : s[N];
        if (s[N]) y <= cp[(N-1)*B + B - WOUT +: WOUT];
    end
endmodule
