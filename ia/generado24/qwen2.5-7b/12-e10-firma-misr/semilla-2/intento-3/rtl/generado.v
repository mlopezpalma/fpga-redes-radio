module carga_misr #(parameter K=4, parameter W=16, parameter POLY=16'hB400, parameter CICLOS=300) (input clk, input rst, output reg [W-1:0] firma, output reg fin);
    reg [K-1:0] l;
    reg [W-1:0] m, a[K-1:0], x[K-1:0];
    reg [CICLOS+32-1:0] cuenta;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer i = 0; i < K; i = i + 1) begin
                l[i] <= 1;
            end
            m <= 0;
            a <= {K{16'h0}};
            x <= {K{16'h0}};
            fin <= 0;
            cuenta <= 0;
        end else begin
            if (cuenta < CICLOS) begin
                l[K-1] <= lfsr(l[K-1]);
                for (integer i = K-2; i >= 0; i = i - 1) begin
                    l[i] <= l[i+1];
                end
                m <= lfsr(m) ^ x[K-1];
                a[0] <= (a[0] + (l[0] ^ l[1])) & {W{1'b1}};
                for (integer i = 1; i < K; i = i + 1) begin
                    a[i] <= (a[i-1] + (l[i] ^ l[(i+1)%K])) & {W{1'b1}};
                end
                x[0] <= 0;
                for (integer i = 1; i < K; i = i + 1) begin
                    x[i] <= a[i-1] ^ x[i-1];
                end
                fin <= 0;
            end else begin
                if (~fin) begin
                    m <= lfsr(m);
                    for (integer i = 0; i < K; i = i + 1) begin
                        a[i] <= (a[(i+K-1)%K] + (l[i] ^ l[(i+1)%K])) & {W{1'b1}};
                    end
                    x[0] <= 0;
                    for (integer i = 1; i < K; i = i + 1) begin
                        x[i] <= a[i-1] ^ x[i-1];
                    end
                end
                fin <= 1;
            end
            if (cuenta < CICLOS + 32) begin
                cuenta <= cuenta + 1;
            end else begin
                fin <= 1;
            end
        end
    end

    function [W-1:0] lfsr(input [W-1:0] v);
        return (v >> 1) ^ {POLY[15], POLY[14:0]} & v[1];
    endfunction

endmodule
