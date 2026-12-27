module convolucion #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    input wire [8*9-1:0] k0, k1, k2, k3, k4, k5, k6, k7, k8,
    input wire [3:0] desp,
    input wire [BPP-1:0] sesgo,
    output reg val_s,
    output reg sof_s,
    output reg dentro,
    output reg [BPP-1:0] pix_s
);

    parameter N = 9;
    reg [N*BPP-1:0] ventana;
    reg [3:0] r, c;

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            pix_s <= 0;
            r <= 4'b0000;
            c <= 4'b0000;
        end else begin
            if (val_e) begin
                ventana <= {9*BPP{1'b0}};
                r <= 4'b0000;
                c <= 4'b0000;
                if (!dentro) dentro <= 1;
            end

            case ({r, c})
                4'b0000: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b0001: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b0010: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b0100: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b0101: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b0110: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b1000: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b1001: ventana[3*r+c*BPP+:BPP] <= pix_e;
                4'b1010: ventana[3*r+c*BPP+:BPP] <= pix_e;
            endcase

            if (c < 2) c <= c + 1;
            else begin
                c <= 4'b0000;
                r <= r + 1;
                if (r == 4'd3) begin
                    dentro <= 1;
                    val_s <= 1;
                    sof_s <= sof_e;
                end else if (c == 2) within_image();
            end
        end
    end

    always @(posedge clk) begin
        if (rst || !val_s) pix_s <= 0;
        else if (!dentro) pix_s <= 0;
        else begin
            reg [15:0] suma;
            suma = k0 * ventana[0] + k1 * ventana[1] + k2 * ventana[2]
                       + k3 * ventana[9] + k4 * ventana[10] + k5 * ventana[11]
                       + k6 * ventana[18] + k7 * ventana[19] + k8 * ventana[20];
            pix_s <= (suma >> desp) + sesgo;
        end
    end

endmodule
