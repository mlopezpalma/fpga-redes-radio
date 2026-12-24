module fft #(parameter N=256, parameter W=16, parameter ESCALA=-1, parameter INVERSA=0) (
    input wire clk,
    input wire rst_n,
    input wire ent_val,
    output reg [W-1:0] out_r [N-1:0],
    output reg [W-1:0] out_i [N-1:0]
);

localparam S = $clog2(N) - 1;
localparam M = N >> (S + 1);
localparam T = 18;

reg [T-3:0] wr [M/2-1:0];
reg [T-3:0] wi [M/2-1:0];

integer s, d, k;

initial begin
    $readmemh("w" + string(M) + ".hex", wr);
    for (k = 0; k < M/2; k = k + 1) begin
        wi[k] = -wr[k];
    end
end

reg [W+T-3:0] r [N-1:0];
reg [W+T-3:0] i [N-1:0];

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        out_r <= {N{1'b0}};
        out_i <= {N{1'b0}};
    end else if (ent_val) begin
        integer j, k;
        reg [W-1:0] x_r [N-1:0];
        reg [W-1:0] x_i [N-1:0];
        
        for (j = 0; j < N; j = j + 1) begin
            x_r[j] = r[j][W+T-3:W];
            x_i[j] = i[j][W+T-3:W];
        end
        
        if (INVERSA == 1) begin
            for (j = 0; j < N; j = j + 1) begin
                reg [2*W+T-3:0] tmp_r, tmp_i;
                tmp_r = x_i[j][2*W+T-3:W];
                tmp_i = -x_r[j][2*W+T-3:W];
                r[j] = {tmp_r[W+T-3:0], 1'b0};
                i[j] = {tmp_i[W+T-3:0], 1'b0};
            end
        end
        
        for (s = S; s >= 0; s = s - 1) begin
            d = N >> (s + 1);
            reg [W+T-3:0] s_r [d-1:0];
            reg [W+T-3:0] s_i [d-1:0];
            for (k = 0; k < d; k = k + 1) begin
                s_r[k] = r[k][2*W+T-3:W];
                s_i[k] = i[k][2*W+T-3:W];
            end
            
            reg [W+T-3:0] ar, ai;
            reg [W+T-3:0] br, bi;
            
            for (k = 0; k < d; k = k + 1) begin
                ar = s_r[k*2];
                ai = s_i[k*2];
                br = s_r[(k*2)+1];
                bi = s_i[(k*2)+1];
                
                reg [W+T-3:0] sr, si;
                sr = ar + br;
                si = ai + bi;
                if (ESCALA < 0 || (ESCALA >> s) & 1) begin
                    sr = sr >> 1;
                    si = si >> 1;
                end
                
                reg [W+T-3:0] dr, di;
                dr = sat(sr, W);
                di = sat(si, W);
                
                r[k*2] = {dr[W+T-3:W], 1'b0};
                i[k*2] = {di[W+T-3:W], 1'b0};
                
                sr = ar - br;
                si = ai - bi;
                if (ESCALA < 0 || (ESCALA >> s) & 1) begin
                    sr = sr >> 1;
                    si = si >> 1;
                end
                
                dr = sat(sr, W);
                di = sat(si, W);
                
                r[(k*2)+1] = {dr[W+T-3:W], 1'b0};
                i[(k*2)+1] = {di[W+T-3:W], 1'b0};
            end
            
            for (j = 0; j < N; j = j + 1) begin
                r[j] = {r[j][W+T-3:W], 1'b0};
                i[j] = {i[j][W+T-3:W], 1'b0};
            end
            
            if (INVERSA == 1) begin
                for (j = 0; j < N; j = j + 1) begin
                    reg [2*W+T-3:0] tmp_r, tmp_i;
                    tmp_r = i[j][2*W+T-3:W];
                    tmp_i = -r[j][2*W+T-3:W];
                    r[j] = {tmp_r[W+T-3:W], 1'b0};
                    i[j] = {tmp_i[W+T-3:W], 1'b0};
                end
            end
        end
        
        for (j = 0; j < N; j = j + 1) begin
            out_r[j] = r[j][W+T-3:W];
            out_i[j] = i[j][W+T-3:W];
        end
    end
end

function [W+T-3:0] sat(input [W+T-3:0] v);
    reg [W+T-3:0] lo, hi;
    lo = (1 << (W - 1)) - 1;
    hi = -(1 << (W - 1));
    return {v[W+T-3:W], 1'b0} > hi ? hi : ({v[W+T-3:W], 1'b0} < lo ? lo : {v[W+T-3:W], 1'b0});
endfunction

function [W+T-3:0] mitad(input [W+T-2:0] v);
    return (v >> 1) + ((v & 1) & ((v >> 1) & 1));
endfunction

endmodule
