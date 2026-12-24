module mac_doble(
    input clk, rst,
    input [7:0] a, w1, w2,
    input val, primero, ultimo,
    output [35:0] sp,
    output reg [(WA-1):0] acc1, acc2,
    output signed [7:0] y1, y2
);

parameter NLOG = 10;
parameter G = 7;
parameter WA = 16 + NLOG;
parameter D = 18; // desplazamiento de w1 dentro de la palabra empaquetada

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
        logic signed [NLOG+G-1:0] s;
        s = p[NLOG+G-1:0];
        acc1 <= (acc1 + s);
        logic signed [(NLOG+G-1):0] sp2 = {p[35:NLOG+G], p[NLOG+G-1]};
        logic signed [(WA-1):0] r;
        r = (acc1 + ((1 << (desp - 1)) if desp else 0)) >> desp;
        y1 <= min(max(r, -128), 127);
    end
end

always @(posedge clk) begin
    if (rst) y2 <= 0;
    else if (val_sal) begin
        logic signed [(NLOG+G-1):0] sp2 = {p[35:NLOG+G], p[NLOG+G-1]};
        logic signed [(WA-1):0] r;
        r = (acc2 + ((1 << (desp - 1)) if desp else 0)) >> desp;
        y2 <= min(max(r, -128), 127);
    end
end

reg val_sal;

assign val_sal = val && (primero || ultimo);

parameter W = WA; // declarar W como parámetro

always @(posedge clk) begin
    if (rst) y1 <= 0;
    else if (val_sal) begin
        logic signed [(WA-1):0] r;
        r = (acc1 + ((1 << (desp - 1)) if desp else 0)) >> desp;
        y1 <= max(r, 0) if relu else r;
    end
end

always @(posedge clk) begin
    if (rst) y2 <= 0;
    else if (val_sal) begin
        logic signed [(WA-1):0] r;
        r = (acc2 + ((1 << (desp - 1)) if desp else 0)) >> desp;
        y2 <= max(r, 0) if relu else r;
    end
end

endmodule
