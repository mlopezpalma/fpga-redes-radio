module vad (
    input wire clk,
    input wire rst,
    input wire val,
    input wire [3:0] b [15:0],
    input wire [7:0] l [15:0],
    output reg voz,
    output reg [11:0] s,
    output reg val_sal
);
    parameter UMBRAL = 550;
    parameter H = 4;

    reg [15:0] sum_bands;
    reg [3:0] cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            voz <= 0;
            s <= 0;
            val_sal <= 0;
            cnt <= 0;
            sum_bands <= 0;
        end else begin
            if (val) begin
                sum_bands <= 0;
                for (integer i = 0; i < 16; i = i + 1) begin
                    sum_bands <= sum_bands + l[i];
                end
                voz <= (sum_bands > UMBRAL);
                if (voz) cnt <= H;
            end else if (cnt != 0) begin
                cnt <= cnt - 1;
            end

            s <= sum_bands;
            val_sal <= cnt != 0;
        end
    end
endmodule
