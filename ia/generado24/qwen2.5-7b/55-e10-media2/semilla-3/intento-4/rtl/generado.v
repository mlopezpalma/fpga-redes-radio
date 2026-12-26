module media2 #(parameter ANCHO=26, parameter C=4) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [8*C-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [8*C-1:0] pix_s
);
    parameter H = ANCHO;
    parameter W = ANCHO;

    reg [31:0] sum_h[0:H/2-1][0:C-1];
    reg [7:0] sum_l[0:H/2-1][0:C-1];
    reg [8*C-1:0] pix_r[0:W-1][0:C-1];
    reg [31:0] sum_pix;
    reg [8*C-1:0] pix_out;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            pix_s <= 8'd0;
            for (integer i = 0; i < H/2; i = i + 1) begin
                for (integer j = 0; j < C; j = j + 1) begin
                    sum_h[i][j] <= 32'd0;
                end
            end
            sum_pix <= 32'd0;
        end else begin
            if (val_e && sof_e) begin
                for (integer i = 0; i < C; i = i + 1) begin
                    pix_r[0][i] <= pix_e[(8*i)+:8];
                    sum_h[0][i] <= sum_h[0][i] + pix_r[0][i];
                end
            end

            for (integer y = 1; y < H/2; y = y + 1) begin
                if (~val_e && sof_e) begin
                    val_s <= 0;
                    sof_s <= 1;
                    sum_pix <= 32'd0;
                end else begin
                    val_s <= 1;
                    sof_s <= 0;
                    for (integer i = 0; i < C; i = i + 1) begin
                        pix_r[y][i] <= pix_e[(8*i)+:8];
                        sum_h[y][i] <= sum_h[y-1][i] + pix_r[y][i];
                    end
                    for (integer x = 0; x < W/2; x = x + 1) begin
                        for (integer i = 0; i < C; i = i + 1) begin
                            sum_pix <= sum_pix + pix_r[y*2][i] + pix_r[(y*2)+1][i];
                        end
                    end
                end
            end

            if (~val_e && sof_e) begin
                val_s <= 0;
                sof_s <= 1;
                for (integer i = 0; i < C; i = i + 1) begin
                    pix_out[(8*i)+:8] <= sum_h[H/2-1][i] >> 2;
                end
            end else begin
                val_s <= 1;
                sof_s <= 0;
                for (integer i = 0; i < C; i = i + 1) begin
                    pix_out[(8*i)+:8] <= sum_pix[31:24] >> 2;
                end
            end

            if ((y == H/2-1) && (~val_e)) begin
                sof_s <= 0;
                val_s <= 0;
                for (integer i = 0; i < C; i = i + 1) begin
                    pix_out[(8*i)+:8] <= sum_h[H/2-1][i] >> 2;
                end
            end

            pix_s <= pix_out;
        end
    end
endmodule
