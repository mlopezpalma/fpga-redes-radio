module mac_sesgo #(parameter NLOG=10, parameter G=7, parameter WA=17+NLOG)
(
    input wire clk,
    input wire rst,
    input wire val,
    input wire primero,
    input wire ultimo,
    input wire signed [7:0] a,
    input wire signed [7:0] w1,
    input wire signed [7:0] w2,
    input wire signed [WA-1:0] sesgo1,
    input wire signed [WA-1:0] sesgo2,
    input wire [4:0] desp,
    input wire relu,
    output reg signed [7:0] y1,
    output reg signed [7:0] y2,
    output reg signed [WA-1:0] acc1,
    output reg signed [WA-1:0] acc2,
    output reg val_sal
);

reg signed [17+NLOG-1:0] P;
reg signed [17+NLOG-1:0] S1, S2;

parameter D = 18;

function empaquetado;
input wire signed [7:0] w1;
input wire signed [7:0] w2;
begin
    begin
        empaquetado = (w1 << D) + w2;
    end
end

function requant;
input reg signed [17+NLOG-1:0] acc;
input reg [4:0] desp;
input reg relu;
begin
    if (desp == 0)
        begin
            requant = {{acc[17+NLOG-1]}, {acc[17+NLOG-2:0]}};
        end
    else
        begin
            requant = {{(acc + ((1 << (desp-1))) >> desp), 1'b0}, {acc[17+NLOG-1-desp+1:0]}};
        end
end

always @(posedge clk)
begin
    if (rst)
        begin
            y1 <= #1 'b0;
            y2 <= #1 'b0;
            acc1 <= #1 'b0;
            acc2 <= #1 'b0;
            val_sal <= #1 0;
        end
    else if (val && primero)
        begin
            P <= #1 a * w1 + (w2 << D);
            S1 <= #1 (P >> D) + ((P & ((1 << D)-1)) >> (D-1));
            S2 <= #1 ((P & ((1 << D)-1)));
            acc1 <= #1 sesgo1;
            acc2 <= #1 sesgo2;
        end
    else if (val && !ultimo)
        begin
            P <= #1 a * empaquetado(w1, w2);
            S1 <= #1 (P >> D) + ((P & ((1 << D)-1)) >> (D-1));
            S2 <= #1 ((P & ((1 << D)-1)));
            acc1 <= #1 acc1 + S1;
            acc2 <= #1 acc2 + S2;
        end
    else if (val && ultimo)
        begin
            y1 <= #1 requant(acc1, desp, relu);
            y2 <= #1 requant(acc2, desp, relu);
            val_sal <= #1 1;
        end
end

endmodule
