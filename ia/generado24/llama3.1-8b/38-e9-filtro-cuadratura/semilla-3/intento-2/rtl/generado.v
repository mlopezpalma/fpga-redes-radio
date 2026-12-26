module cuadratura_filtro #(parameter PW = 32, parameter K = 4) (
    input clk,
    input rst,
    input [PW-1:0] a,
    input [PW-1:0] b,
    output reg [PW-1:0] pos,
    output reg err
);

reg [2*PW-1:0] sa, sb;
reg [PW-1:0] fa, fb, pa, pb, na, nb;

always @(posedge clk) begin
    if (rst) begin
        sa <= 3'd3 * a;
        sb <= 3'd3 * b;
        fa <= a;
        fb <= b;
        pa <= a;
        pb <= b;
        na <= 0;
        nb <= 0;
        pos <= 0;
        err <= 0;
    end else begin
        sa[2*PW-1:PW] <= (sa[PW-1:0] >> 1) | (a << PW);
        sb[2*PW-1:PW] <= (sb[PW-1:0] >> 1) | (b << PW);

        fa <= a;
        fb <= b;

        pa <= fa;
        pb <= fb;

        for (int i = 0; i < 2; i++) begin
            string s = ("ab"[i]);
            reg f = (sa[PW+i] >> 1) & 1;
            reg n = na[i];

            if (f != fa)
                n = 0;
            else if (n == (K - 1))
                f = 1;
            else
                n += 1;

            fa[i] <= f;
            na[i] <= n;
        end

        reg ca = fa[0] ^ fb[0];
        reg cb = fa[1] ^ fb[1];

        if (ca != cb)
            pos <= _c2(pos - 1, PW);

        if (ca & cb)
            err <= 1;
    end
end

function [PW-1:0] _c2(input [PW-1:0] v, input w);
    v &= ((1 << w) - 1);
    return v - (1 << w) if (v >> (w - 1)) else v;
endfunction

assign pos = _c2(pos, PW);

endmodule
