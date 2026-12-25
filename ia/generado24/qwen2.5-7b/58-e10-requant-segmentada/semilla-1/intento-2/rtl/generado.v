module mac_seg #(
    parameter NLOG=10,
    parameter G=7,
    parameter WA=16+NLOG
) (
    input clk, rst,
    input val,
    input [7:0] primero,
    input [7:0] ultimo,
    input signed [7:0] a,
    input signed [7:0] w1,
    input signed [7:0] w2,
    input [4:0] desp,
    output reg signed [7:0] relu,
    output reg signed [7:0] y1, y2,
    output reg [WA-1:0] acc1, acc2,
    output val_sal
);
    localparam D = 18;

    always @(posedge clk) begin
        if (rst) begin
            val_sal <= 0;
            acc1 <= 0;
            acc2 <= 0;
            y1 <= 0;
            y2 <= 0;
            relu <= 0;
        end else if (val) begin
            reg signed [35:0] k;
            reg signed [26:0] p;

            k <= w1 << D + w2;
            p <= k * a;
            acc1 <= acc1 + {p[35:18], p[17:0]};
            acc2 <= acc2 + p[35:18];
        end
    end

    always @(posedge clk) begin
        if (rst || val) begin
            y1 <= 0;
            y2 <= 0;
            relu <= 0;
        end else if (~val && ~rst) begin
            y1 <= acc1[WA-1:19] >> D;
            y2 <= acc2[WA-1:18] >> D;
            relu <= max(y1, 0);
        end
    end

    function signed requant(signed x, int d);
        return (x + (1 << (d - 1))) >> d;
    endfunction

endmodule
