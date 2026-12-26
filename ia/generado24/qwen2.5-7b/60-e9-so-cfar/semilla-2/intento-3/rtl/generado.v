module cfar_so #(
    parameter N=128,
    parameter WP=35,
    parameter H=4,
    parameter G=2,
    parameter FT=8,
    parameter WT=12,
    parameter TQ=87,
    parameter KMIN=1,
    parameter KMAX=63,
    parameter CB=4,
    parameter C=15
) (
    input wire clk,
    input wire rst,
    input wire [CB-1:0] ent_val,
    input wire [CB-1:0] ent_k,
    input wire [WP-1:0] ent_pot,
    output reg det_val,
    output reg [CB-1:0] det_k,
    output reg det,
    output reg ocu_val,
    output reg [C-1:0] ocu_mask,
    output reg ocupado
);

    // Referencias para el cálculo de Z_izq y Z_der
    function integer referencias(input integer k);
        return (k >= H && k < N - H) ? {H, 2*G, H} : '0;
    endfunction

    reg [WT-1:0] sum_izq;
    reg [WT-1:0] sum_der;
    reg [FT+15:0] z;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            det_val <= 0;
            det_k <= 0;
            det <= 0;
            ocu_val <= 0;
            ocu_mask <= 0;
            ocupado <= 1;
        end else begin
            integer k, i, j;

            sum_izq <= 0;
            sum_der <= 0;

            for (k = KMIN; k <= KMAX; k = k + 1) begin : loop_k
                det_val <= ent_val;
                det_k <= ent_k;
                z <= '0;

                // Calcular Z_izq y Z_der
                for (i = 0; i < H; i = i + 1) begin : loop_suma_izq
                    j = k - i - 1;
                    if (j >= 0 && j < N) sum_izq <= sum_izq + ent_pot[j];
                end

                for (i = 0; i < H; i = i + 1) begin : loop_suma_der
                    j = k + i - G - 1;
                    if (j >= 0 && j < N) sum_der <= sum_der + ent_pot[j];
                end

                // Calcular Z y det
                z[FT+14:0] <= {2{sum_izq[H-1:0]}};
                z[FT+15] <= (sum_izq > sum_der);
                det_val <= 0;
                det_k <= k;
                det <= (z & {TQ, TQ}) > {TQ, min(sum_izq, sum_der)};
                ocu_val <= ent_val;
                ocu_mask <= {C{ent_k}};
                ocupado <= 1;
            end
        end
    end

    function integer min(input [WT-1:0] a, input [WT-1:0] b);
        return (a < b) ? a : b;
    endfunction
endmodule
