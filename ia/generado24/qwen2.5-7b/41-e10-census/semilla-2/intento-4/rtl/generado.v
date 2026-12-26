module estereo_census #(parameter ANCHO=160, parameter D=16, parameter DW=$clog2(D)) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire [7:0] sof_e,
    input wire [7:0] izq_e,
    input wire [7:0] der_e,
    output reg val_s,
    output reg [7:0] sof_s,
    output reg dentro_s,
    output reg [DW-1:0] disp_s,
    output reg [3:0] coste_s
);
    reg [2:0][ANCHO-1:0] cl;
    reg [2:0][ANCHO-1:0] cr;
    reg [7:0] y, x;
    integer d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 8'b0;
            dentro_s <= 0;
            disp_s <= DW-1'd0;
            coste_s <= 4'd0;
            cl[0] <= 0;
            cl[1] <= 0;
            cl[2] <= 0;
            cr[0] <= 0;
            cr[1] <= 0;
            cr[2] <= 0;
        end else if (val_e) begin
            y <= sof_e >> 3;
            x <= sof_e & 7;
            if (y >= 2 && x >= D + 1) begin
                for (integer d = 0; d < D; d = d + 1) begin
                    cl[2][x - d] <= |(izq_e < cl[0][x - d]);
                    cr[2][x - d] <= |(der_e < cr[0][x - d]);
                end

                reg [3:0] costes[D-1:0];
                for (integer d = 0; d < D; d = d + 1) begin
                    costes[d] <= $countones(cl[2][x - d]) ^ cr[2][x - d];
                end

                d <= $min(costes);
                disp_s <= d;
                coste_s <= costes[d];
                val_s <= 1;
                dentro_s <= 1;
            end else begin
                val_s <= 0;
                dentro_s <= 0;
            end
        end
    end

    always @(posedge clk) begin
        reg [31:0] pc[0:255];
        for (integer i = 0; i < 256; i = i + 1) begin
            if (i == 0)
                pc[i] <= 32'd0;
            else
                pc[i] <= pc[i-1] + (i & 1 ? 1 : -1);
        end
    end
endmodule
