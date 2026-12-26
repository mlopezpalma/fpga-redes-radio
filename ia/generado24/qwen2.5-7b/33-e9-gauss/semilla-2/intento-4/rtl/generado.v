module gauss #(parameter ANCHO=160, parameter BPP=8) (input clk, input rst, input val_e, input sof_e, input [BPP-1:0] pix_e, output reg val_s, output reg sof_s, output reg [BPP-1:0] pix_s);
    reg [2*BPP-1:0] suma;
    reg [4:0] ventana_x, ventana_y, index;
    reg dentro;

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            pix_s <= 0;
            dentro <= 0;
            suma <= 0;
            ventana_x <= 0;
            ventana_y <= 0;
        end else begin
            if (val_e && !sof_e) begin
                $display("val_e: %b, sof_e: %b", val_e, sof_e);
                dentro <= 1;
                for (integer i = 0; i < 9; i = i + 1) begin
                    index = i - 4;
                    if (index >= 0 && index < ANCHO && ventana_y >= 0 && ventana_y < ANCHO) begin
                        $display("Index: %0d, pix_e[index * BPP + i % 3]: %b", index, pix_e[index * BPP + i % 3]);
                        suma <= suma + pix_e[index * BPP + i % 3];
                    end else begin
                        dentro <= 0;
                    end
                end
            end

            if (dentro && (ventana_x == 4) && (ventana_y == 4)) begin
                val_s <= 1;
                sof_s <= 1;
                pix_s <= suma >> 4; // Redondeo al más cercano
                $display("suma: %0d, pix_s: %b", suma, pix_s);
                ventana_x <= 0;
                ventana_y <= 0;
            end else if (dentro) begin
                ventana_x <= ventana_x + 1;
                if (ventana_x == 9) begin
                    ventana_x <= 0;
                    ventana_y <= ventana_y + 1;
                end
            end

            if (sof_e) begin
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                suma <= 0;
                ventana_x <= 0;
                ventana_y <= 0;
            end
        end
    end
endmodule
