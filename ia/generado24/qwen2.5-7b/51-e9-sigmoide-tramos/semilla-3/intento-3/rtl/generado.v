module sigmoide (
    input wire clk,
    input wire rst,
    input wire val,
    input wire [11:0] a,
    output reg y = 0,
    output reg val_sal = 0
);
    parameter LATENCIA = 3;
    reg [7:0] y_reg1, y_reg2, y_reg3;
    reg [15:0] c [0:15], d [0:15];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            y_reg1 <= 0;
            y_reg2 <= 0;
            y_reg3 <= 0;
        end else if (val) begin
            reg [9:0] k, f;
            k = (a + 2048) >> 8;
            f = a & 255;
            case (k)
                16: c[16] = 32768;
                15: c[15] = 32768 - 256;
                14: c[14] = 32512;
                13: c[13] = 32096;
                12: c[12] = 31344;
                11: c[11] = 30384;
                10: c[10] = 29280;
                9: c[9] = 28032;
                8: c[8] = 26720;
                7: c[7] = 25360;
                6: c[6] = 23944;
                5: c[5] = 22512;
                4: c[4] = 21088;
                3: c[3] = 19704;
                2: c[2] = 18368;
                1: c[1] = 16992;
                0: c[0] = 15600;
            endcase
            d[0] = 0;
            for (integer i = 0; i < 15; i = i + 1) begin
                d[i+1] = c[i+1] - c[i];
            end
            reg [31:0] v;
            v = {c[k], 16'b0} + ((d[k] * f) >> 8);
            y_reg1 <= v[23:16];
            y_reg2 <= v[15:8];
            y_reg3 <= v[7:0];
        end
    end

    always @(posedge clk) begin
        if (val_sal) begin
            #1; val_sal <= 0;
            #1; y <= y_reg1 + (y_reg2 << 8);
            #1; y <= min(y + 128, 255);
        end else if (val) begin
            #1; val_sal <= 1;
            #1; y_reg1 <= y_reg1 + (y_reg2 << 8);
            #1; y_reg2 <= y_reg3;
            #1; y_reg3 <= v[7:0];
        end else begin
            #1; val_sal <= 0;
            #1; y <= 0;
        end
    end

endmodule
