module media2 #(parameter ANCHO=26, parameter C=4)(
    input wire clk,
    input wire rst,
    input wire val_e,
    output reg sof_s,
    input wire sof_e,
    input wire [8*C-1:0] pix_e,
    output reg [8*C-1:0] pix_s
);
    reg [7:C*32-1:0] sum_line[ANCHO/2];
    reg [8*C-1:0] sum_pix;
    integer i, j;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sof_s <= 0;
            pix_s <= 0;
            for (i = 0; i < ANCHO/2; i = i + 1) begin
                sum_line[i] <= 0;
            end
            sum_pix <= 0;
        end else if (val_e && !sof_e) begin
            case ({sof_e, i})
                2'b00: begin
                    sum_line[i/2][8*C-1:0] <= pix_e;
                end
                2'b01: begin
                    sum_line[i/2][8*C-1+8*C:2*8*C-1] <= pix_e;
                end
                default: begin
                    for (j = 0; j < C; j = j + 1) begin
                        sum_line[i/2][8*j+7:8*j] <= {sum_line[i/2][8*j+7:8*j], sum_line[i/2][8*j+7:8*j]} + pix_e[8*j+7:8*j];
                    end
                end
            endcase
        end else if (sof_e) begin
            for (i = 0; i < ANCHO/2; i = i + 1) begin
                sum_pix <= {sum_pix[8*C-1:0], sum_line[i]};
            end
            sof_s <= 1;
            pix_s <= sum_pix >> 2;
        end else if (!sof_e && val_e) begin
            for (i = 0; i < C; i = i + 1) begin
                sum_pix[8*i+7:8*i] <= {sum_pix[8*i+7:8*i], sum_pix[8*i+7:8*i]} + pix_e[8*i+7:8*i];
            end
        end else if (!val_e && sof_s) begin
            sof_s <= 0;
            for (i = 0; i < C; i = i + 1) begin
                sum_pix[8*i+7:8*i] <= {sum_pix[8*i+7:8*i], sum_pix[8*i+7:8*i]} >> 2;
            end
        end
    end
endmodule
