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
    reg [7:0] t;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc <= 0;
            t <= 0;
            y <= 0;
            val_sal <= 0;
        end else if (val & primero & ~ultimo) begin
            // Initialize accumulator with the bias term
            acc <= sesgo;
            // Perform bit-by-bit multiplication and addition
            for (integer i = 0; i < BW; i = i + 1) begin
                if (w[BW-1-i]) begin
                    acc += x << i;
                end
            end
            // Right shift by (desp - 1)
            t <= {acc[WA-1:BW] >> (desp - 1)};
            // Floor division by 2^desp and add 1/2
            y <= ((t + 1) >> 1);
            val_sal <= 0;
        end else if (~primero & ~ultimo) begin
            y <= y;
            val_sal <= 1;
        end else if (~primero & ultimo) begin
            y <= t;
            val_sal <= 1;
        end
    end

endmodule
