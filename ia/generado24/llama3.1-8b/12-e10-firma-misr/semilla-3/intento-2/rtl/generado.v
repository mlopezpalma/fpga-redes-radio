module carga_misr (
    input clk,
    input rst,
    output reg firma [15:0],
    output fin
);

parameter K = 4;
parameter W = 16;
parameter POLY = 16'hB400;
parameter CICLOS = 300;

reg [K-1:0] l;
reg [W-1:0] a, x, m;
reg [31:0] cuenta;
reg fin_reg;

function [W-1:0] paso_lfsr (input [W-1:0] m, input [W-1:0] poly);
    reg [W-1:0] res;
    begin
        res[W-1] = 1'b0;
        for (int i = W-2; i >= 0; i--)
            if ((m[i+1] == 1) ^ (i[0] == 1))
                res[i] = poly[i];
        return res;
    end
endfunction

always @(posedge clk)
    if (rst) begin
        cuenta <= 'h0;
        m <= 'h0;
        l <= {K{1'b1}};
        a <= '{W{1'b0}};
        x <= '{W{1'b0}};
        fin_reg <= 1'b0;
    end else begin
        if (cuenta < CICLOS) begin
            cuenta <= (cuenta + 1);
            m <= lfsr(m, POLY) ^ x[K-1];
            l <= {l[K-2], lfsr(l[K-1])};
            a <= a | ((l | l[1]) << 1);
            x <= {x[0], ~a[W-1] & m};
        end else
            fin_reg <= 1'b1;
    end

assign firma = paso_lfsr(m, POLY) ^ (rst ? 'h0 : x[K-1]);
assign fin = fin_reg;

endmodule

function [W-1:0] lfsr (input [W-1:0] m, input [W-1:0] poly);
    reg [W-1:0] res;
    begin
        res[W-1] = 1'b0;
        for (int i = W-2; i >= 0; i--)
            if ((m[i+1] == 1) ^ (i[0] == 1))
                res[i] = poly[i];
        return res;
    end
endfunction
