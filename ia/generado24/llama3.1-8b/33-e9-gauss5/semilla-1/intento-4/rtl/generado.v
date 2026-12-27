// Módulo para el filtro Gaussiano 5x5 separable
module gauss5 (
    input clk,
    input rst,
    input val_e, // Síncrono, activo alto
    input [BPP-1:0] pix_e, // Entrada de píxel en BPP bits
    output sof_s, // Primer píxel de la imagen
    output reg [BPP-1:0] out_pix_s, // Salida del píxel en BPP bits
    input val_s, // Síncrono, activo alto
    input [BPP-1:0] pix_s,
    output sof_e, // Primer píxel de la imagen
    output reg [BPP-1:0] out_pix_e // Salida del píxel en BPP bits
);

parameter ANCHO = 160;
parameter BPP = 8;

reg [ANCHO*BPP-1:0] memoria; // Memoria para las cuatro líneas anteriores de cada columna

// Registros para la suma vertical (1,4,6,4,1) de cada columna
reg [BPP*5-1:0] s_v;
reg [BPP*5-1:0] s_v_reg[4];

// Registros para las sumas verticales horizontales
reg [BPP*5-1:0] s_h[4];

wire [BPP-1:0] pix_s_temp;

parameter G = {1, 4, 6, 4, 1}; // Constante para el filtro Gaussiano

always @(posedge clk) begin
    if (rst) begin
        sof_e <= 0;
        sof_s <= 0;
        memoria <= '0;
        s_v <= '0;
        for (int i = 0; i < 4; i++) begin
            s_v_reg[i] <= '0;
            s_h[i] <= '0;
        end
    end else if (val_e) begin
        // Lectura de la memoria en una etapa y escritura en la siguiente
        for (int c = 0; c < ANCHO; c++) begin
            memoria[c*BPP+BPP-1: c*BPP] <= {pix_e, memoria[c*BPP+BPP-1:BPP]};
        end

        // Suma vertical (1,4,6,4,1) de cada columna
        for (int c = 0; c < ANCHO; c++) begin
            s_v_reg[0][BPP*5-1: BPP*4] <= memoria[c*BPP+BPP-1:BPP*BPP-1];
            s_v_reg[0][BPP*3+BPP-1: BPP*2+BPP] <= memoria[c*BPP+2*BPP-1:BPP*BPP-1];
            s_v_reg[0][BPP*1+BPP-1: 0] <= memoria[c*BPP+3*BPP-1:BPP*BPP-1];

            for (int i = 1; i < 4; i++) begin
                s_v_reg[i][BPP*5-1: BPP*4] <= s_v_reg[i-1][BPP*5-1: BPP*4];
                s_v_reg[i][BPP*3+BPP-1: BPP*2+BPP] <= s_v_reg[i-1][BPP*3+BPP-1: BPP*2+BPP];
                s_v_reg[i][BPP*1+BPP-1: 0] <= s_v_reg[i-1][BPP*1+BPP-1: 0];

                s_h[i][BPP*5-1: BPP*4] <= s_h[i-1][BPP*5-1: BPP*4];
                s_h[i][BPP*3+BPP-1: BPP*2+BPP] <= s_h[i-1][BPP*3+BPP-1: BPP*2+BPP];
                s_h[i][BPP*1+BPP-1: 0] <= s_h[i-1][BPP*1+BPP-1: 0];

                // Suma vertical horizontal
                for (int r = 0; r < 5; r++) begin
                    for (int c = 0; c < 5; c++) begin
                        if (r == 2 && c == 2) begin
                            s_h[i][BPP*4+BPP*r+BPP*c] <= '0;
                        end else begin
                            s_h[i][BPP*4+BPP*r+BPP*c] <= s_v_reg[0][BPP*5-1: BPP*4] * G[r] + s_v_reg[0][BPP*3+BPP-1: BPP*2+BPP] * G[c] + s_h[i-1][BPP*4+BPP*r+BPP*c];
                        end
                    end
                end
            end

            // Suma vertical (1,4,6,4,1) de cada columna
            for (int r = 0; r < 5; r++) begin
                s_v[BPP*5-1: BPP*4] <= memoria[c*BPP+BPP-1:BPP*BPP-1] * G[r];
                s_v[BPP*3+BPP-1: BPP*2+BPP] <= s_v_reg[0][BPP*5-1: BPP*4] * G[r] + memoria[c*BPP+2*BPP-1:BPP*BPP-1] * G[c];
                s_v[BPP*1+BPP-1: 0] <= s_h[3][BPP*4+BPP*r+BPP*c];
            end
        end

        // Salida del píxel (y, x) es la ventana de las líneas y-4 ... y y las columnas x-4 ... x
        if (s_v[BPP*1+BPP-1: 0] >= 128) begin
            sof_s <= 1;
            pix_s_temp <= s_v[BPP*5-1: BPP*4];
        end else begin
            sof_s <= 0;
            pix_s_temp <= '0;
        end

        // Redondeo al más cercano ((suma + 128) >> 8)
        if (s_v[BPP*5-1: BPP*4] >= 128) begin
            sof_e <= 1;
            out_pix_e <= s_v[BPP*5-1: BPP*4];
        end else begin
            sof_e <= 0;
            out_pix_e <= '0;
        end

    end
end

always @(posedge clk) begin
    if (rst) begin
        sof_s <= 0;
    end else if (val_e) begin
        sof_s <= sof_s;
        out_pix_s <= {pix_s_temp, out_pix_s[BPP-1:0]};
    end
end

// Latencia exacta de 4 ciclos de val_e a val_s
always @(posedge clk) begin
    if (rst) begin
        sof_s <= 0;
        out_pix_e <= '0;
    end else if (val_e) begin
        sof_s <= sof_s;
        out_pix_s <= {pix_s_temp, out_pix_s[BPP-1:0]};
    end
end

endmodule
