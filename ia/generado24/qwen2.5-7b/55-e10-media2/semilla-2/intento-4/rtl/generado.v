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
    reg [8*C-1:0] sum_h [H/2-1:0][W];
    integer i, j;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            for (i = 0; i < H/2; i = i + 1) begin
                for (j = 0; j < W; j = j + 1) begin
                    sum_h[i][j] <= 0;
                end
            end
        end else if (val_e & sof_e) begin
            val_s <= 1;
            sof_s <= 1;
            for (i = 0; i < H/2; i = i + 1) begin
                for (j = 0; j < W/2; j = j + 1) begin
                    sum_h[i][2*j] <= sum_h[i][2*j] + pix_e[8*C*(i*2+j+1)-1:8*C*(i*2+j)] + 2;
                end
            end
        end else if (val_e & ~sof_e) begin
            val_s <= 0;
            sof_s <= 0;
        end else if (~val_e & sof_e) begin
            for (i = 0; i < H/2; i = i + 1) begin
                sum_h[i][W-1] <= 0;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pix_s <= 0;
        end else if (val_e & sof_e) begin
            for (i = 0; i < H/2; i = i + 1) begin
                for (j = 0; j < W/2; j = j + 1) begin
                    // Calcular el índice de memoria para pix_s
                    integer idx;
                    idx = 8*C * i * 4 + 32 * j;

                    // Asignar los valores calculados
                    pix_s[idx+7:idx] <= sum_h[i][2*j] >> 2;
                    pix_s[idx+15:idx+8] <= sum_h[i][2*j] >> 2;
                    pix_s[idx+23:idx+16] <= sum_h[i][2*j+1] >> 2;
                    pix_s[idx+31:idx+24] <= sum_h[i][2*j+1] >> 2;
                end
            end
        end
    end
endmodule
