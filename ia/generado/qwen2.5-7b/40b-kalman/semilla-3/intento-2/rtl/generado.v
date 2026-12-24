module kalman #(
    parameter FS = 16,
    parameter FP = 16,
    parameter WP = 48,
    parameter KB = 24,
    parameter SK = 4,
    parameter WY = 25,
    parameter GAMMA = 16,
    parameter NREJ = 10
) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [FS-1:0] w,
    input wire [WP-1:0] z,
    output reg [31:0] theta,
    output reg [31:0] sesgo,
    output reg anom,
    output reg [KB-1:0] k0
);

    typedef struct packed {
        logic [FS-1:0] w;
        logic [WP-1:0] z;
    } entrada_t;

    typedef struct packed {
        logic [31:0] theta;
        logic [31:0] sesgo;
        logic anom;
        logic [KB-1:0] k0;
    } salida_t;

    localparam WP2 = WP + 16;
    localparam KBmSK = KB + SK;
    localparam WYmFP = WY - FP;
    localparam MAXCYC = 90;
    reg [WP2-1:0] P00, P01, P11, Q00, Q11, R, P00_, P01_, P11_;
    reg [KBmSK-1:0] K1;
    reg [KB-1:0] K0, nrech;
    wire [WP2-1:0] y, S, p00_, p01_, p11_, yi2;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            P00 <= 1 << 28;
            P01 <= 0;
            P11 <= 1 << 22;
            Q00 <= 43 << FP;
            Q11 <= 1024;
            R <= 9_000_000;
            K0 <= 0;
            K1 <= 0;
            nrech <= 0;
            anom <= 1'b0;
        end else begin
            if (val_ent) begin
                P00_ = P00 - 2 * P01 + P11 + Q00;
                P01_ = P01 - P11;
                P11_ = P11 + Q11;

                y = z << FS - (z + w - b);
                S = P00_ + R;

                yi2 = y >> WYmFP;
                anom <= (yi2[KB-1] || ((yi2 & {WYmFP{1'b1}}) * yi2) > GAMMA * S);

                if (!anom && !nrech[NREJ-1:0]) begin
                    K0 = P00_ / S;
                    K1 = P01_ / S;

                    theta <= theta + K0 * y;
                    sesgo <= sesgo + K1 * y;
                    P00 <= P00 - K0 * P00_;
                    P01 <= P01 - K0 * P01_;
                    P11 <= P11 - K1 * P01_;

                    nrech <= 0;
                end else begin
                    theta <= theta + w - b;
                    sesgo <= sesgo;
                    P00_ <= P00;
                    P01_ <= P01;
                    P11_ <= P11;

                    if (!nrech[NREJ-1:0]) nrech <= nrech + 1;
                end
            end else begin
                theta <= theta;
                sesgo <= sesgo;
                anom <= 0;
                k0 <= 0;
            end
        end
    end

endmodule
