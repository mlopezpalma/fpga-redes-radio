module cfar #(
    parameter N = 128,
    parameter WP = 35,
    parameter H = 4,
    parameter G = 2,
    parameter FT = 8,
    parameter WT = 12,
    parameter TQ = 87,
    parameter KMIN = 1,
    parameter KMAX = 63,
    parameter CB = 4,
    parameter C = 15
)(
    input clk,
    input rst,
    input ent_val,
    input [integer($clog2(N))-1:0] ent_k,
    input [WP-1:0] ent_pot,
    output reg det_val,
    output reg [integer($clog2(N))-1:0] det_k,
    output reg det,
    output reg ocu_val,
    output reg [C-1:0] ocu_mask,
    output reg ocupado
);
    localparam B = integer($clog2(N));
    localparam WZ = WP + integer($clog2(real(2 * H)));
    
    reg [WP-1:0] mem [N-1:0];
    reg [B-1:0] k, dir, k0, k1, k2, k3;
    reg s, v0, pri0, ult0, v1, pri1, ult1, fin2, fin3, cierra;
    reg [WP-1:0] q, y;
    reg [WZ-1:0] z;
    reg [WP+FT-1:0] lado_y;
    reg [WZ+WT-1:0] lado_z;
    reg [N/2-1:0] dets;

    always @(posedge clk) begin
        if (rst) begin
            ocu <= 1'b0;
            k <= {B{1'b0}};
            s <= 0;
        end else if (!ocu && ent_val && unsigned(ent_k) == N - 1) begin
            mem[to_integer(unsigned(ent_k))] <= ent_pot;
            ocu <= 1'b1;
            k <= KMIN;
            s <= 0;
        end else if (s < 2 * H) begin
            v0 = 1'b0;
            dir <= k;
            pri0 = 1'b0;
            ult0 = 1'b0;
            k0 <= k;
            if (s == 2 * H - 1) begin
                s <= 0;
                if (k < KMAX) k <= k + 1;
                else ocu <= 1'b0;
            end else s <= s + 1;
        end else if (!rst && v1) begin
            q <= mem[to_integer(dir)];
            v1 = v0 & !rst;
            pri1 = pri0;
            ult1 = ult0;
            k1 <= k0;
            if (pri1) y <= q;
            else z <= z + q;
        end else if (!rst && fin2) begin
            lado_y <= {WP+FT{y[WP-1]}};
            lado_z <= z * TQ;
            fin3 = 1'b0;
            k2 <= k1;
        end else if (!rst && fin3) begin
            mayor = (lado_y > lado_z);
            det_val <= 1'b0;
            det_k <= k2;
            det <= mayor;
            dets <= {N/2{mayor}};
            cierra = 1'b0;
        end else if (!rst && fin3 && k2 == KMAX) begin
            ocu_val <= 1'b1;
            for (integer ch = 1; ch <= C; ch = ch + 1) begin
                ocu_mask[ch-1] <= dets[(CB*ch - 1)] | dets[(CB*ch)] | dets[(CB*ch + 1)];
            end
        end else if (!rst && fin3) begin
            cierra <= 1'b1;
        end
    end

endmodule
