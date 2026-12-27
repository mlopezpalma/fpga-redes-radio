module gradiente #(parameter ANCHO = 160, parameter BPP = 8) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP - 1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [BPP - 1:0] pix_s
);

// Módulo ventana3x3 ya existente
ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana_i (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),
    .val_s(val_s),
    .sof_s(sof_s),
    .dentro(dentro),
    // No se puede pasar una ventana de 72 bits como un solo bit
    .ventana(0)
);

// Compara píxeles de la ventana con el modelo y calcula gradiente
reg [BPP - 1:0] max_w, min_w;
reg [9*BPP-1:0] ventana;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_s <= 1'b0;
        sof_s <= 1'b0;
        max_w <= 0;
        min_w <= 0;
        ventana <= 0;
    end else begin
        // Si dentro = 0, pix_s es 0
        if (!dentro) begin
            pix_s <= 0;
        end
        // Sino, calcula el gradiente de la ventana
        else begin
            for (int i = 0; i < 9; i++) begin
                reg [BPP - 1:0] w;
                w = ventana[i*BPP +: BPP];
                if (i == 3) begin
                    max_w <= w;
                    min_w <= w;
                end else if (w > max_w) begin
                    max_w <= w;
                end else if (w < min_w) begin
                    min_w <= w;
                end
            end
            // pix_s = max(w) - min(w)
            pix_s <= max_w - min_w;
        end
    end
end

// Sincronizadores de píxeles
reg dentro;

endmodule
