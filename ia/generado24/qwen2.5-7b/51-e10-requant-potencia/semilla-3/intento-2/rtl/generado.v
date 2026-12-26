module neurona_pot2 #(parameter BX=8, parameter BW=8, parameter NLOG=8, parameter WA=BX+BW+NLOG+1) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire primero,
    input wire ultimo,
    input wire [BX-1:0] x,
    input wire [BW-1:0] w,
    input wire [WA-1:0] sesgo,
    input wire [5:0] desp,
    output reg [BX-1:0] y,
    output reg val_sal
);
    reg [WA-1:0] acc;
    reg [NLOG-1:0] shift_val;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc <= 0;
            shift_val <= 0;
            y <= 0;
            val_sal <= 0;
        end else if (val && !ultimo) begin
            // Accumulate the weighted sum and bias
            acc <= sesgo + {WA{1'b0}} + {{NLOG{1'b0}}, x} * w;
        end else if (!primero && !ultimo) begin
            // Shift right by desp - 1, add 1/2, floor, then shift left by 1 bit
            acc <= (acc >> (desp - 1)) + 1;
            y <= {BX{1'b0}} + (acc >> 1);
        end else if (ultimo) begin
            val_sal <= 1;
            // Clamp the result between 0 and 2^BX-1
            y <= max(0, min((y << 1), (1 << BX) - 1));
        end
    end

    function [BX-1:0] max;
        input [BX-1:0] a, b;
        max = a > b ? a : b;
    endfunction

    function [BX-1:0] min;
        input [BX-1:0] a, b;
        min = a < b ? a : b;
    endfunction
endmodule
