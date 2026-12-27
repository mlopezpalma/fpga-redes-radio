module gauss5 #(parameter ANCHO=160, parameter BPP=8) (input clk, input rst, input val_e, input sof_e, input [BPP-1:0] pix_e, output reg val_s, output reg sof_s, output reg [BPP-1:0] pix_s);
    localparam ANCHOWORDS = ANCHO/4;
    reg [3*ANCHO*BPP-1:0] mem [ANCHOWORDS-1:0];
    wire [BPP-1:0] line[4];
    reg [24:0] sum_h [4:0];
    reg [8:0] y, x;

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            pix_s <= 0;
            for (int i = 0; i < ANCHOWORDS; i++) mem[i] <= 0;
            y <= 0;
            x <= 0;
            sum_h <= 0;
        end else if (val_e) begin
            if (sof_e) begin
                y <= 0;
                x <= 4;
            end else if (x < ANCHO-4) begin
                for (int i = 0; i < 5; i++) line[i] <= mem[(y+i)[7:2]*ANCHOWORDS + (x)[3:0]];
                sum_h[0] <= line[1][BPP-1:0] + line[2][BPP-1:0] + line[3][BPP-1:0];
                for (int i = 4; i > 0; i--) begin
                    sum_h[i] <= sum_h[i-1] + line[i-1][BPP-1:0] - line[i+1][BPP-1:0];
                end
                y <= y;
                x <= x + 1;
            end else if (x == ANCHO-4) begin
                for (int i = 0; i < 5; i++) line[i] <= mem[(y+i)[7:2]*ANCHOWORDS + (x)[3:0]];
                sum_h[0] <= line[1][BPP-1:0] + line[2][BPP-1:0] + line[3][BPP-1:0];
                for (int i = 4; i > 0; i--) begin
                    sum_h[i] <= sum_h[i-1] + line[i-1][BPP-1:0] - line[i+1][BPP-1:0];
                end
                val_s <= 1;
                sof_s <= (y == 4);
                pix_s <= (sum_h[4] >> 8) + 128;
            end else if (x >= ANCHO-3 && y < ANCHO-4) begin
                for (int i = 0; i < 5; i++) line[i] <= mem[(y+i)[7:2]*ANCHOWORDS + (x)[3:0]];
                sum_h[0] <= line[1][BPP-1:0] + line[2][BPP-1:0] + line[3][BPP-1:0];
                for (int i = 4; i > 0; i--) begin
                    sum_h[i] <= sum_h[i-1] + line[i-1][BPP-1:0] - line[i+1][BPP-1:0];
                end
                val_s <= 1;
                sof_s <= (y == ANCHO-5);
                pix_s <= (sum_h[4] >> 8) + 128;
            end else if (x >= ANCHO-3 && y >= ANCHO-4) begin
                for (int i = 0; i < 5; i++) line[i] <= mem[(y+i)[7:2]*ANCHOWORDS + (x)[3:0]];
                sum_h[0] <= line[1][BPP-1:0] + line[2][BPP-1:0] + line[3][BPP-1:0];
                for (int i = 4; i > 0; i--) begin
                    sum_h[i] <= sum_h[i-1] + line[i-1][BPP-1:0] - line[i+1][BPP-1:0];
                end
                val_s <= 1;
                sof_s <= 1;
                pix_s <= (sum_h[4] >> 8) + 128;
            end else begin
                for (int i = 0; i < 5; i++) line[i] <= mem[(y+i)[7:2]*ANCHOWORDS + 4];
                sum_h[0] <= line[1][BPP-1:0] + line[2][BPP-1:0] + line[3][BPP-1:0];
                for (int i = 4; i > 0; i--) begin
                    sum_h[i] <= sum_h[i-1] + line[i-1][BPP-1:0] - line[i+1][BPP-1:0];
                end
                y <= y + 1;
                x <= 4;
            end
        end
    end

endmodule
