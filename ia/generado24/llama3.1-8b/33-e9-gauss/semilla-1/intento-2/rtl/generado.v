module gauss #(parameter ANCHO = 160, parameter BPP = 8) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,

    output reg val_s,
    output reg sof_s,
    output reg [BPP-1:0] pix_s
);

reg [2*BPP-1:0] ventana[8];

// Ventana de 9 píxeles a 2 ciclos después
always @(posedge clk)
begin
    if (rst) begin
        for (int i = 0; i < 8; i++) begin
            ventana[i] <= {BPP{1'b0}};
        end
    end else begin
        if (val_e && !sof_e) begin
            ventana[0] <= {pix_e[BPP-1:0], BPP{1'b0}, pix_e[BPP-1:0]};
            ventana[1] <= {BPP{1'b0}, pix_e[BPP-1:0], BPP{1'b0}};
            ventana[2] <= {pix_e[BPP-1:0], BPP{1'b0}, pix_e[BPP-1:0]};
            ventana[3] <= {BPP{1'b0}, pix_e[BPP-1:0], BPP{1'b0}};
            ventana[4] <= {pix_e[BPP-1:0], BPP{1'b0}, pix_e[BPP-1:0]};
            ventana[5] <= {BPP{1'b0}, pix_e[BPP-1:0], BPP{1'b0}};
            ventana[6] <= {pix_e[BPP-1:0], BPP{1'b0}, pix_e[BPP-1:0]};
            ventana[7] <= {BPP{1'b0}, pix_e[BPP-1:0], BPP{1'b0}};
        end
    end
end

// Aplicar núcleo Gaussiano 3x3 con redondeo al más cercano
always @(posedge clk)
begin
    if (rst) begin
        val_s <= 1'b0;
        sof_s <= 1'b0;
        pix_s[BPP-1:0] <= {BPP{1'b0}};
    end else begin
        if (val_e && !sof_e) begin
            // Calcula la suma de los píxeles en la ventana
            reg [2*BPP-1:0] suma;
            for (int i = 0; i < BPP; i++) begin
                suma[BPP*i+BPP-1:BPP*i] += ventana[4][BPP*i+BPP-1:BPP*i];
                suma[BPP*i+BPP-1:BPP*i] += ventana[3][BPP*i+BPP-1:BPP*i];
                suma[BPP*i+BPP-1:BPP*i] += ventana[2][BPP*i+BPP-1:BPP*i];
                suma[BPP*i+BPP-1:BPP*i] += ventana[1][BPP*i+BPP-1:BPP*i];
                suma[BPP*i+BPP-1:BPP*i] += ventana[0][BPP*i+BPP-1:BPP*i];
                suma[BPP*i+BPP-1:BPP*i] += ventana[5][BPP*i+BPP-1:BPP*i];
                suma[BPP*i+BPP-1:BPP*i] += ventana[6][BPP*i+BPP-1:BPP*i];
                suma[BPP*i+BPP-1:BPP*i] += ventana[7][BPP*i+BPP-1:BPP*i];
            end

            // Redondea la suma al más cercano
            reg [2*BPP-1:0] redondeada;
            for (int i = 0; i < BPP; i++) begin
                if (suma[BPP-1-i] >= 8'd128) begin
                    redondeada[BPP-1-i] <= 8'b11111111;
                end else if (suma[BPP-1-i] < 8'd128) begin
                    redondeada[BPP-1-i] <= 8'b00000000;
                end else begin
                    redondeada[BPP-1-i] <= suma[BPP-1-i][BPP-1];
                end
            end

            // Val_s y sof_s se actualizan a la salida del procesador
            val_s <= 1'b1;
            sof_s <= !redondeada[BPP-1];

            // pix_s se actualiza con el valor redondeado
            for (int i = 0; i < BPP; i++) begin
                pix_s[BPP-1-i] <= redondeada[BPP-1-i];
            end
        end
    end
end

// Fuera de la imagen, pix_s es igual a 0
always @(posedge clk)
begin
    if (rst) begin
        val_s <= 1'b0;
        sof_s <= 1'b0;
        pix_s[BPP-1:0] <= {BPP{1'b0}};
    end else begin
        if (!val_e && sof_e) begin
            for (int i = 0; i < BPP; i++) begin
                pix_s[i] <= 8'b00000000;
            end
        end
    end
end

endmodule
