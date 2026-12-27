// Módulo gradiente: gradiente morfológico en grises, máximo menos mínimo de los nueve píxeles de la ventana 3x3
module gradiente #(parameter ANCHO = 160, parameter BPP = 8) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP-1:0] pix_e,
    output reg val_s,
    output sof_s,
    output [BPP-1:0] pix_s
);

// Módulo ventana3x3 (ya existe)
ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),
    .salida val_s,
    .sof_s(sof_s),
    .dwithin(dwithin),
    .ventana(ventana)
);

// Máximo y mínimo de la ventana
reg [BPP-1:0] max_w, min_w;

always @(posedge clk) begin
    if (rst) begin
        max_w <= 0;
        min_w <= $high(BPP);
    end else if (val_e) begin
        // Buscar máximo y mínimo en la ventana
        for (int i = 0; i < 9; i++) begin
            reg [BPP-1:0] w = ventana[i*BPP+:BPP];
            max_w <= $greater(max_w, w) ? max_w : w;
            min_w <= $less(min_w, w) ? min_w : w;
        end

        // Calcular gradiente
        pix_s <= (dwithin == 1) ? $sub(max_w, min_w) : 0;

        val_s <= 1;
    end else begin
        val_s <= 0;
    end
end

// Almacenar la ventana en un registro para el segundo ciclo
reg [9*BPP-1:0] ventana_reg;

always @(posedge clk) begin
    if (rst) begin
        ventana_reg <= 0;
    end else if (val_e) begin
        ventana_reg <= ventana;
    end
end

// Actualizar la ventana para el segundo ciclo
assign ventana = val_e ? ventana_reg : ventana;

endmodule
