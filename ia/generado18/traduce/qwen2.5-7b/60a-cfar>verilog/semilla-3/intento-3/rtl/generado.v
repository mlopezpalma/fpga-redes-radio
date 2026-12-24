module cfar #(
    parameter N = 128, WP = 35,
    parameter H = 4, G = 2,
    parameter FT = 8, WT = 12, TQ = 87,
    parameter KMIN = 1, KMAX = 63,
    parameter CB = 4, C = 15
) (
    input clk, rst,
    input ent_val,
    input [integer($clog2(N))-1:0] ent_k,
    input [WP-1:0] ent_pot,
    output reg det_val,
    output [integer($clog2(N))-1:0] det_k,
    output det,
    output ocu_val,
    output [C-1:0] ocu_mask,
    output reg ocupado
);
    localparam B = integer($clog2(N));
    localparam WZ = WP + integer($clog2(real(2 * H)));

    reg [N-1:0] mem;
    reg [B-1:0] k, dir, k0, k1, k2, k3;
    reg s;
    reg ocu;
    reg v0, pri0, ult0, v1, pri1, ult1, fin2, fin3, cierra;
    reg [WP-1:0] q, y;
    reg [WZ-1:0] z;
    reg [WP+FT-1:0] lado_y;
    reg [WZ+WT-1:0] lado_z;
    reg [N/2-1:0] dets;

    always @(posedge clk) begin
        if (rst) begin
            ocu <= 1'b0;
        end else if (!ocu && ent_val && ent_k == N - 1) begin
            ocu <= 1'b1;
            k <= KMIN;
            s <= 0;
        end else if (s < 2 * H) begin
            v0 = 1'b1;
            dir = k;
            if (s == 0) begin
                dir = k;
            end else if (s <= H) begin
                dir = k - G - s;
            end else begin
                dir = k + G + s - H;
            end
            pri0 = (s == 0);
            ult0 = (s == 2 * H);
            k0 = k;
            if (s == 2 * H) begin
                s <= 0;
                if (k < KMAX) begin
                    k <= k + 1;
                end else begin
                    ocu <= 1'b0;
                end
            end else begin
                s <= s + 1;
            end
        end
    end

    always @(posedge clk) begin
        if (!rst && ent_val) begin
            mem[ent_k] <= ent_pot;
        end
    end

    always @(posedge clk) begin
        v1 = (v0 & !rst);
        pri1 = pri0;
        ult1 = ult0;
        k1 = k0;
        if (v1) begin
            q = mem[dir];
            y = {WP{q[WP-1]}}; // 2^FT bits
            z = 0;
            fin2 = 1'b0;
            if (pri1) begin
                y <= q;
                z <= 0;
            end else begin
                z <= z + q;
            end
        end
    end

    always @(posedge clk) begin
        lado_y = {WP{y[WP-1]}} << FT; // Shift left to align with z
        lado_z = z * TQ;
        fin3 = (v1 & ult1 & !rst);
        k2 = k1;
        if (fin3) begin
            dets[k2 / 2] <= (lado_y > lado_z);
        end
    end

    always @(posedge clk) begin
        cierra = fin3 & (k2 == KMAX) & !rst;
        ocu_val <= cierra;
        if (cierra) begin
            for (integer ch = 1; ch <= C; ch = ch + 1) begin
                ocu_mask[ch - 1] <= dets[(CB * ch - 1)] | dets[CB * ch] | dets[CB * ch + 1];
            end
        end
    end

    always @(posedge clk) begin
        det_val <= fin3 & !rst;
        det_k <= k2;
        det <= (lado_y > lado_z);
        if (!rst && fin3) begin
            dets[k2 / 2] <= (lado_y > lado_z);
        end
    end

    assign ocupado = ocu_val;

endmodule
