module ventana3x3 #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP-1:0] pix_e[BPP],
    output logic val_s,
    output logic sof_s,
    output logic dentro,
    output reg [(3*BPP+7):0] ventana[9]
);

reg [(ANCHO-1)*2*BPP + 7:0] memoria;
reg [BPP-1:0] pix_ant[BPP];
reg [BPP-1:0] linea_ant[(ANCHO-1)*BPP];

always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        dentro <= 0;
        ventana <= '{default:0};
    end else begin
        if (val_e) begin
            pix_ant[BPP-1] <= pix_e[BPP-1];
            for (int i = BPP-2; i >= 0; i--) begin
                pix_ant[i] <= pix_e[i];
            end
            linea_ant[(ANCHO-1)*BPP-1] <= {pix_e[BPP-1], pix_e[BPP-2]};
            for (int i = ANCHO*2*BPP-3; i >= 0; i--) begin
                linea_ant[i] <= {pix_e[BPP-1], pix_e[BPP-2]};
            end
        end

        if (sof_e) begin
            dentro <= 0;
            ventana[9] <= '{default:0};
            for (int i = 0; i < 9; i++) begin
                ventana[i][BPP*i+:BPP] <= memoria[(i*3)*BPP + BPP-1:BPP];
            end
        end

        if ((sof_e && !val_s) || val_e) begin
            dentro <= (pix_e[BPP-1] >= 2*BPP/8);
            for (int i = 0; i < 9; i++) begin
                ventana[i][BPP*i+:BPP] <= memoria[(i*3)*BPP + BPP-1:BPP];
            end

            if (!sof_e) begin
                for (int i = 0; i < ANCHO; i++) begin
                    memoria[(ANCHO-2+i)*BPP+BPP-1:BPP] <= linea_ant[i*BPP];
                end
                for (int i = 0; i < BPP; i++) begin
                    memoria[(i+ANCHO-3)*BPP + BPP - 1:BPP] <= pix_ant[i];
                end

                for (int i = 0; i < ANCHO; i++) begin
                    linea_ant[i*BPP] <= memoria[(i+ANCHO-2)*BPP+BPP-1];
                end
            end
        end
    end
end

always @(posedge clk) begin
    if (!rst && val_e) begin
        val_s <= 1;
    end else begin
        val_s <= 0;
    end
end

always @(posedge clk) begin
    if (sof_e || !val_s) begin
        sof_s <= 1;
    end else begin
        sof_s <= 0;
    end
end

endmodule
