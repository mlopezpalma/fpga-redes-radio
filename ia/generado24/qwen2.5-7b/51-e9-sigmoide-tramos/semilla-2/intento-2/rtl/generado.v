module sigmoide (
    input clk,
    input rst,
    input val,
    input [11:0] a,
    output reg y = 0,
    output reg val_sal = 0
);

localparam WIDTH_A = 12;
localparam WIDTH_Y = 8;
localparam LATENCY = 3;

reg [15:0] c [0:15];
reg [15:0] d [0:15];
wire k, f;
assign k = (a + 2048) >> 8;
assign f = a & 255;

always @(posedge clk or posedge rst)
begin
    if (rst)
    begin
        c <= '{16{16'b0}};
        d <= '{16{16'b0}};
        y <= 0;
        val_sal <= 0;
    end
    else if (val)
    begin
        case (k)
            0: c[0] <= 429538176; // round(65536 / (1 + exp(-(-8 - 8))))
            1: c[1] <= 429538176;
            2: c[2] <= 429538176;
            3: c[3] <= 429538176;
            4: c[4] <= 429538176;
            5: c[5] <= 429538176;
            6: c[6] <= 429538176;
            7: c[7] <= 429538176;
            8: c[8] <= 655360000; // round(65536 / (1 + exp(-0)))
            9: c[9] <= 655360000;
            10: c[10] <= 655360000;
            11: c[11] <= 655360000;
            12: c[12] <= 655360000;
            13: c[13] <= 655360000;
            14: c[14] <= 655360000;
            15: c[15] <= 838873600; // round(65536 / (1 + exp(-(16 - 8))))
            default: c[k] <= 0;
        endcase
        d[0] <= c[1] - c[0];
        for (integer i = 1; i < 16; i = i + 1)
        begin
            d[i] <= c[i+1] - c[i];
        end
        val_sal <= 1;
    end
end

always @(posedge clk or posedge rst)
begin
    if (rst)
    begin
        y <= 0;
    end
    else if (val_sal && (LATENCY == 3))
    begin
        reg [31:0] v = c[k] + ((d[k] * f) >> 8);
        y <= min((v + 128) >> 8, 255);
    end
end

function [7:0] min;
input [31:0] a, b;
begin
    if (a < b)
        min = a[7:0];
    else
        min = b[7:0];
end
endfunction

endmodule
