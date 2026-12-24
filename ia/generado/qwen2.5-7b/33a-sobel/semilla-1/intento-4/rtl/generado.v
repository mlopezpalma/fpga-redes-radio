module ventana3x3 #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg dentro,
    output reg [9*BPP-1:0] ventana
);

    localparam LAT_VENTANA = 2;
    reg [2:0] r, c;
    reg [7:0] mem [ANCHO-1:0];
    wire [3:0] col, fila;

    always @(posedge clk) begin
        if (rst) begin
            r <= 2'b00;
            c <= 2'b00;
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            ventana <= 9'B0;
        end else if (val_e) begin
            case ({r, c})
                4'b0000: mem[ANCHO-1] <= {2{pix_e}};
                4'b0001: mem[ANCHO-2] <= {2{pix_e}};
                4'b0010: mem[ANCHO-3] <= {2{pix_e}};
                4'b0100: mem[ANCHO-4] <= {2{pix_e}};
                4'b0101: mem[ANCHO-5] <= {2{pix_e}};
                4'b0110: mem[ANCHO-6] <= {2{pix_e}};
                4'b1000: mem[ANCHO-7] <= {2{pix_e}};
                4'b1001: mem[ANCHO-8] <= {2{pix_e}};
                4'b1010: mem[ANCHO-9] <= {2{pix_e}};
            endcase

            if (r < LAT_VENTANA) begin
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                ventana <= 9'B0;
            end else if (c == ANCHO-1) begin
                val_s <= 1;
                sof_s <= 1;
                within_window = (r >= 2 && c >= 2);
                if (within_window) begin
                    dentro <= 1;
                    ventana[3*BPP+7:3*BPP] = mem[ANCHO-1][BPP-1:0];
                    ventana[6*BPP+7:3*BPP+8] = mem[ANCHO-2][BPP-1:0];
                    ventana[9*BPP+7:6*BPP+8] = mem[ANCHO-3][BPP-1:0];
                    ventana[12*BPP+7:9*BPP+8] = mem[ANCHO-4][BPP-1:0];
                    ventana[15*BPP+7:12*BPP+8] = mem[ANCHO-5][BPP-1:0];
                    ventana[18*BPP+7:15*BPP+8] = mem[ANCHO-6][BPP-1:0];
                    ventana[21*BPP+7:18*BPP+8] = mem[ANCHO-7][BPP-1:0];
                    ventana[24*BPP+7:21*BPP+8] = mem[ANCHO-8][BPP-1:0];
                    ventana[27*BPP+7:24*BPP+8] = mem[ANCHO-9][BPP-1:0];
                end else begin
                    dentro <= 0;
                    ventana <= 9'B0;
                end
            end else begin
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                ventana <= 9'B0;
                c <= c + 1;
            end
        end
    end

    assign col = c;
    assign fila = r;

endmodule
