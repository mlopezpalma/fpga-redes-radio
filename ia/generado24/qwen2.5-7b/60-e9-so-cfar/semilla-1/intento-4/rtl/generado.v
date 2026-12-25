module cfar_so #(parameter N=128, WP=35, H=4, G=2, FT=8, WT=12, TQ=87, KMIN=1, KMAX=63, CB=4, C=15) (input clk, input rst, input ent_val, input [CB-1:0] ent_k, input [WP-1:0] ent_pot, output reg det_val, output reg [CB-1:0] det_k, output reg det, output reg ocu_val, output reg [C-1:0] ocu_mask);
    wire [N-1:0] s;
    generate
        genvar i;
        for (i = 0; i < N; i = i + 1) begin : sumas
            assign s[i] = ent_val ? ent_pot[i] : 0;
        end
    endgenerate

    reg [31:0] zi, zd;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            det_val <= 0;
            det_k <= 0;
            det <= 0;
            ocu_val <= 0;
            ocu_mask <= 4'b0000;
        end else if (ent_val) begin
            zi <= 0;
            zd <= 0;
            for (int k = KMIN; k <= KMAX; k = k + 1) begin : calculos
                reg [31:0] r_izq, r_der;
                // Ensure that the indices are constant expressions
                if ((k * 2 + G - 1) < N && (k * 2) < N) begin
                    r_izq[H-1:0] = s[k*2+G-1:k*2];
                    r_der[H+:H] = s[(k+1)*2+G-1:(k+1)*2];
                end else begin
                    // Handle out-of-bound indices if necessary
                    r_izq <= 0;
                    r_der <= 0;
                end
                
                if (r_izq[H-1:H-1] < r_der[H:H]) begin
                    zi <= zi + r_izq[H-1:H-1];
                    zd <= zd + r_der[H:H];
                end else begin
                    zi <= zi + r_der[H-1:H-1];
                    zd <= zd + r_izq[H:H];
                end
            end
            
            det_val <= 1;
            det_k <= ent_k;
            ocu_val <= 1;
            // Ensure that the concatenation operand is a constant expression
            ocu_mask <= {C{zi[31:24] > (TQ * (zd[31:24]) >> 7) ? 1 : 0}};
        end
    end
endmodule
