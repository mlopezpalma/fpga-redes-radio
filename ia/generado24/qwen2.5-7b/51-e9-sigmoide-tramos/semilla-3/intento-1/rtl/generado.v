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
                16: c[k] = 32768;
                15: c[k] = 32768 - 256;
                14: c[k] = 32512;
                13: c[k] = 32096;
                12: c[k] = 31344;
                11: c[k] = 30384;
                10: c[k] = 29280;
                9: c[k] = 28032;
                8: c[k] = 26720;
                7: c[k] = 25360;
                6: c[k] = 23944;
                5: c[k] = 22512;
                4: c[k] = 21088;
                3: c[k] = 19704;
                2: c[k] = 18368;
                1: c[k] = 16992;
                0: c[k] = 15600;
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
        if (val) begin
            val_sal <= 0;
            #1; val_sal <= 1;
            #1; y <= y_reg1 + (y_reg2 << 8);
            #1; y <= min(y + 128, 255);
        end
    end

endmodule
