module mac_seg #(parameter NLOG=10, parameter G=7, parameter WA=16+NLOG) (
    input clk,
    input rst,
    input val,
    input [7:0] primero,
    input [7:0] ultimo,
    input [7:0] a,
    input [7:0] w1,
    input [7:0] w2,
    input [4:0] desp,
    output reg relu,
    output [7:0] y1,
    output [7:0] y2,
    output [WA-1:0] acc1,
    output [WA-1:0] acc2,
    output val_sal
);
    localparam D = 18;
    reg [35:0] k;
    reg [35:0] P;
    reg [16+G-1:0] S1, S2;
    reg [WA-1:0] acc1_int, acc2_int;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            k <= 36'b0;
            P <= 36'b0;
            S1 <= 0;
            S2 <= 0;
            acc1_int <= 0;
            acc2_int <= 0;
            y1 <= 8'd0;
            y2 <= 8'd0;
            acc1 <= 0;
            acc2 <= 0;
            val_sal <= 0;
        end else if (val) begin
            k = w1 << D + w2;
            P = k * a;
            S1, S2 = {P[35:18], P[17:0]};
            for (integer i = 0; i < G; i = i + 1) begin
                acc1_int = acc1_int + S1[i*16 +: 16];
                acc2_int = acc2_int + S2[i*16 +: 16];
            end
        end else if (primero || ultimo) begin
            y1 = {acc1_int[7:0] + (acc1_int[8] ? 9'd1 : 9'd0), 1'b0};
            y2 = {acc2_int[7:0] + (acc2_int[8] ? 9'd1 : 9'd0), 1'b0};
            acc1 <= y1;
            acc2 <= y2;
            val_sal <= 1;
        end
    end

    always @(posedge clk) begin
        if (!rst && val) begin
            relu <= (y1 > 127 || y2 > 127);
        end
    end
endmodule
