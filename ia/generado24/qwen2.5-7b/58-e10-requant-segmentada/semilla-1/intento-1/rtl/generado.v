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
    reg signed [35:0] k;
    reg signed [26:0] p;
    reg signed [WA-1:0] s1, s2;

    always @(posedge clk) begin
        if (rst) begin
            val_sal <= 0;
            acc1 <= 0;
            acc2 <= 0;
        end else if (val) begin
            k <= w1 << D + w2;
            p <= k * a;
            s1, s2 <= {p[35:18], p[17:0]};
            acc1 <= acc1 + s1;
            acc2 <= acc2 + s2;
        end
    end

    always @(posedge clk) begin
        if (rst || val) begin
            y1 <= 0;
            y2 <= 0;
            relu <= 0;
        end else if (~val && ~rst) begin
            y1 <= {acc1[WA-1:19] >> D, acc1[D-1:D]};
            y2 <= {acc2[WA-1:19] >> D, acc2[D-1:D]};
            relu <= max(y1, 0);
        end
    end

    function signed requant(signed x, int d);
        return (x + (1 << (d - 1))) >> d;
    endfunction

    assign y1 = requant(acc1, D, 1);
    assign y2 = requant(acc2, D, 1);

endmodule
