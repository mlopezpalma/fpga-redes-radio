module mac_doble(
    input clk, rst,
    input [7:0] a, w1, w2,
    input val, primero, ultimo,
    output [35:0] sp,
    output reg [W-1:0] acc1, acc2,
    output signed [7:0] y1, y2
);

parameter NLOG = 10;
parameter G = 7;
parameter WA = 16 + NLOG;

reg [(NLOG+G-1):0] p;

always @(posedge clk) begin
    if (rst) begin
        acc1 <= 0;
        acc2 <= 0;
    end else if (val) begin
        p <= {w1 << D, w2};
        for (int i = 0; i < G; i++) begin
            if ((i == 0 && primero) || (i == G-1 && ultimo)) begin
                sp[35+i*D] <= p[D];
                sp[i+D] <= p[(D-1)-i];
            end else begin
                p <= {p[G], p[(G-1)-1]};
            end
        end
        acc1 <= (acc1 + sp[NLOG:0]);
        acc2 <= (acc2 + sp[35:NLOG+G]);
    end
end

always @(posedge clk) begin
    if (rst) y1 <= 0;
    else if (val_sal) begin
        y1 <= requant(acc1, desp, relu);
    end
end

always @(posedge clk) begin
    if (rst) y2 <= 0;
    else if (val_sal) begin
        y2 <= requant(acc2, desp, relu);
    end
end

reg [(WA-1):0] acc;

assign val_sal = val && (primero || ultimo);

parameter D = 18; // desplazamiento de w1 dentro de la palabra empaquetada

function [35:0] separa;
    input [D+G-1:0] p;
    begin
        logic [D-1:0] lo;
        logic signed [17:0] s2;
        logic signed [18:D-1] s1;

        lo = p & ((1 << D) - 1);
        s2 = lo - (1 << D) if lo >> (D-1) else lo;
        s1 = (p >> D) + (lo >> (D-1));
        return {s1, s2};
    end
endfunction

function [WA-1:0] requant;
    input [(WA+D-1):0] acc, d, relu;
    begin
        logic signed [WA-1:0] r;

        r = (acc + ((1 << (d - 1)) if d else 0)) >> d;
        r = min(max(r, -128), 127);
        return max(r, 0) if relu else r;
    end
endfunction

endmodule
