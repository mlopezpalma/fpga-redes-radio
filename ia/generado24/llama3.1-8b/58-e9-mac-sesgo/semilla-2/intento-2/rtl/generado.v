module mac_sesgo (
    input clk,
    input rst,
    input val,
    input primero,
    input ultimo,
    input signed [7:0] a,
    input signed [7:0] w1,
    input signed [7:0] w2,
    input signed [WA-1:0] sesgo1,
    input signed [WA-1:0] sesgo2,
    input [4:0] desp,
    input relu,
    output reg signed [8:0] y1,
    output reg signed [8:0] y2,
    output reg signed [WA-1:0] acc1,
    output reg signed [WA-1:0] acc2,
    output val_sal
);

wire signed [18+WA-1:0] k;
wire signed [35:0] p;

reg signed [17+NLOG-1:0] acc1_reg, acc2_reg;
reg signed [8:0] y1_reg, y2_reg;

parameter NLOG = 10;
parameter G = 7;
parameter WA = 17 + NLOG;
parameter D = 18; // Desplazamiento de w1 dentro de la palabra empaquetada

always @(posedge clk) begin
    if (rst) begin
        y1 <= 0;
        y2 <= 0;
        acc1 <= 0;
        acc2 <= 0;
    end else if (val && primero) begin
        k <= (w1 << D) + w2;
        p <= k * a;
    end else if (val && ultimo) begin
        wire signed [18:0] s2, s1;
        assign {s2, s1} = separa(p);
        acc1 <= acc1_reg + s1;
        acc2 <= acc2_reg + s2;
        if (desp == 0) begin
            y1 <= p[35:28];
            y2 <= p[27:20];
        end else begin
            wire signed [8:0] r;
            assign r = (acc1 + ((1 << (desp-1)) if (desp != 0) else 0)) >> desp;
            assign y1 = max(r, -128);
            assign y2 = max(r, -128);
            if (relu) begin
                y1 <= max(y1, 0);
                y2 <= max(y2, 0);
            end
        end
        acc1_reg <= acc1;
        acc2_reg <= acc2;
        val_sal <= 1'b1;
    end else begin
        y1 <= 0;
        y2 <= 0;
        acc1 <= 0;
        acc2 <= 0;
        val_sal <= 1'b0;
    end
end

module separa (
    input signed [35:0] p,
    output wire signed [18:0] s2,
    output wire signed [17:0] s1
);
assign {s2, s1} = p[27:20], p[35:28];
endmodule

module requant (
    input signed [17+NLOG-1:0] acc,
    input [4:0] desp,
    output wire signed [8:0] y
);
wire signed [8:0] r;
assign r = (acc + ((1 << (desp-1)) if (desp != 0) else 0)) >> desp;
y <= max(r, -128);
endmodule

// Módulo para aplicar la función de activación relu
module relu_func (
    input signed [8:0] y,
    output wire signed [8:0] out_y
);
assign out_y = (relu) ? max(y, 0) : y;
endmodule

// Instanciar los módulos internos
separa separa_inst (
    .p(p),
    .s2(s2),
    .s1(s1)
);

requant requant_inst (
    .acc(acc1),
    .desp(desp),
    .y(y1)
);

relu_func relu_func_inst (
    .y(y1),
    .out_y(out_y)
);

endmodule
