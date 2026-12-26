module mac_seg(
    input clk,
    input rst,
    input [7:0] val,
    input [1:0] primero,
    input [1:0] ultimo,
    input [7:0] a,
    input [7:0] w1,
    input [7:0] w2,
    output reg [4:0] desp,
    output reg relu,
    output reg [7:0] y1,
    output reg [7:0] y2,
    output wire [WA-1:0] acc1,
    output wire [WA-1:0] acc2,
    output wire val_sal
);

parameter NLOG = 10;
parameter G = 7;
parameter WA = 16 + NLOG;

reg [17:0] P;
reg [18:0] k;
reg [35:0] p;
reg [4:0] i;
reg [WA-1:0] acc1_reg, acc2_reg;

always @(posedge clk) begin
    if (rst) begin
        desp <= 0;
        relu <= 0;
        y1 <= 0;
        y2 <= 0;
        acc1 <= 0;
        acc2 <= 0;
    end else begin
        if (primero == 2'b00 && ultimo == 2'b11) begin
            k = {w1, w2};
            p = k * a;
            P = p >> D;
            s2 = p[17:0];
            s1 = p[35:18] + p[17];
            acc1_reg <= acc1_reg + s1;
            acc2_reg <= acc2_reg + s2;
        end else if (primero == 2'b01 && ultimo == 2'b10) begin
            k = {w1, w2};
            p = k * a;
            P = p >> D;
            s2 = p[17:0];
            s1 = p[35:18] + p[17];
            acc1_reg <= acc1_reg + s1;
            acc2_reg <= acc2_reg + s2;
        end else if (primero == 2'b10 && ultimo == 2'b01) begin
            k = {w1, w2};
            p = k * a;
            P = p >> D;
            s2 = p[17:0];
            s1 = p[35:18] + p[17];
            acc1_reg <= acc1_reg + s1;
            acc2_reg <= acc2_reg + s2;
        end else if (primero == 2'b11 && ultimo == 2'b00) begin
            k = {w1, w2};
            p = k * a;
            P = p >> D;
            s2 = p[17:0];
            s1 = p[35:18] + p[17];
            acc1_reg <= acc1_reg + s1;
            acc2_reg <= acc2_reg + s2;
        end
    end

    if (ultimo == 2'b01) begin
        desp <= 5;
        relu <= 0;
        y1 <= P[35:28];
        y2 <= P[27:20];
        acc1 <= acc1_reg;
        acc2 <= acc2_reg;
        val_sal <= 1;
    end else if (ultimo == 2'b10) begin
        desp <= 5;
        relu <= 0;
        y1 <= P[35:28];
        y2 <= P[27:20];
        acc1 <= acc1_reg;
        acc2 <= acc2_reg;
        val_sal <= 1;
    end else if (ultimo == 2'b11) begin
        desp <= 6;
        relu <= 1;
        y1 <= (P + ((1 << (desp-1)) if (desp != 0) else 0)) >> desp;
        y2 <= (acc2_reg + ((1 << (desp-1)) if (desp != 0) else 0)) >> desp;
        acc1 <= acc1_reg;
        acc2 <= acc2_reg;
        val_sal <= 1;
    end
end

always @* begin
    y1 = $signed(y1);
    y2 = $signed(y2);
    acc1 = $signed(acc1);
    acc2 = $signed(acc2);
end

parameter D = 18;

endmodule
