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
    output reg [WA-1:0] acc1, acc2
);
    localparam D = 18;

    always @(posedge clk) begin
        if (rst) begin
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
            // Reemplazamos la parte baja de acc1 con los bits válidos
            y1 <= acc1[WA-1:19] >> D;
            // Reemplazamos la parte baja de acc2 con los bits válidos
            y2 <= acc2[WA-1:18] >> D;
            // Implementación de la función max en Verilog
            relu <= (y1 >= 0) ? y1 : 0;
        end
    end

endmodule
