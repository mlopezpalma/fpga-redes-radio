module fft #(parameter N=256, parameter W=16, parameter ESCALA=-1, parameter INVERSA=0) (
    input wire clk,
    input wire rst_n,
    input wire ent_val,
    output reg [W-1:0] out_real [N-1:0],
    output reg [W-1:0] out_imag [N-1:0]
);
    parameter S = $clog2(N);
    localparam M = 8;
    reg [W-1:0] x_real [N-1:0];
    reg [W-1:0] x_imag [N-1:0];
    reg [W-1:0] w_real [M-1:0][255:0];
    reg [W-1:0] w_imag [M-1:0][255:0];
    integer k;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_real <= {N{1'b0}};
            out_imag <= {N{1'b0}};
            x_real <= {N{1'b0}};
            x_imag <= {N{1'b0}};
        end else if (ent_val) begin
            // Read W_M^k values from w{M}.hex and store them in w_real and w_imag
            for (k = 0; k < M-1; k = k + 1) begin
                $readmemh("rtl/w" + string'(M) + ".hex", {w_real[k], w_imag[k]});
            end
            
            // FFT algorithm implementation
            reg [W+15:0] tmp_real;
            reg [W+15:0] tmp_imag;
            integer s, d;

            for (s = 0; s < S; s = s + 1) begin : stage
                integer D = N >> (s + 1);
                reg [W-1:0] wr [D-1:0];
                reg [W-1:0] wi [D-1:0];
                for (k = 0; k < D-1; k = k + 1) begin
                    wr[k] = w_real[(s + $clog2(D)) % M][k];
                    wi[k] = w_imag[(s + $clog2(D)) % M][k];
                end
                
                integer r = N >> s;
                reg [W-1:0] ar [r-1:0];
                reg [W-1:0] ai [r-1:0];
                for (i = 0; i < r; i = i + 1) begin
                    ar[i] = x_real[(i << s) | (s == S-1 ? 0 : $clog2(D))];
                    ai[i] = x_imag[(i << s) | (s == S-1 ? 0 : $clog2(D))];
                end
                
                reg [W-1:0] br [r-1:0];
                reg [W-1:0] bi [r-1:0];
                for (i = 0; i < r; i = i + 1) begin
                    br[i] = x_real[((i << s) | (s == S-1 ? 0 : $clog2(D))) ^ D - 1];
                    bi[i] = x_imag[((i << s) | (s == S-1 ? 0 : $clog2(D))) ^ D - 1];
                end
                
                reg [W-1:0] sr [r-1:0];
                reg [W-1:0] si [r-1:0];
                for (i = 0; i < r; i = i + 1) begin
                    sr[i] = ar[i] + br[i];
                    si[i] = ai[i] + bi[i];
                end
                
                reg [W-1:0] dr [r-1:0];
                reg [W-1:0] di [r-1:0];
                for (i = 0; i < r; i = i + 1) begin
                    dr[i] = ar[i] - br[i];
                    di[i] = ai[i] - bi[i];
                end
                
                if (ESCALA < 0 || (ESCALA >> s) & 1) begin
                    for (i = 0; i < r; i = i + 1) begin
                        sr[i] = sr[i] >> 1;
                        si[i] = si[i] >> 1;
                        dr[i] = dr[i] >> 1;
                        di[i] = di[i] >> 1;
                    end
                end
                
                for (i = 0; i < r; i = i + 1) begin
                    tmp_real = sr[i] * wr[i] - si[i] * wi[i];
                    tmp_imag = sr[i] * wi[i] + si[i] * wr[i];
                    dr[i] = {tmp_real[W+15:W]} >> (W-2);
                    di[i] = {tmp_imag[W+15:W]} >> (W-2);
                end
                
                for (i = 0; i < r; i = i + 1) begin
                    sr[i] = sat(dr[i], W);
                    si[i] = sat(di[i], W);
                end
                
                for (i = 0; i < r; i = i + 1) begin
                    x_real[(i << s) | (s == S-1 ? 0 : $clog2(D))] <= sr[i];
                    x_imag[(i << s) | (s == S-1 ? 0 : $clog2(D))] <= si[i];
                end
            end
            
            // Reorder to natural order and inverse if necessary
            integer rev;
            for (k = 0; k < N; k = k + 1) begin
                out_real[k] = x_real[rev];
                out_imag[k] = x_imag[rev];
                rev = $signed({{S{1'b0}}, {k}});
            end
            
            if (INVERSA == 1) begin
                for (k = 0; k < N; k = k + 1) begin
                    out_real[k], out_imag[k] <= out_imag[k], out_real[k];
                end
            end
        end
    end

    function [W-1:0] sat(input [W+15:0] v);
        return {W{1'b0}} + (v[W+15:W] >> 2) - ((v[W+15:W] & 3) == 3);
    endfunction

endmodule
