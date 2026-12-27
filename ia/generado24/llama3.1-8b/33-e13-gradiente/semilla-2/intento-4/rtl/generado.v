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
reg [9*BPP-1:0] ventana;
reg dentro;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_s <= 1'b0;
        sof_s <= 1'b0;
        dentro <= 1'b0;
        ventana <= 0;
    end else begin
        // Si no hay entrada nueva, no hacer nada
        if (!val_e) begin
            dentro <= dentro;
            ventana <= ventana;
        end
        // Sino, calcular la ventana y el gradiente
        else begin
            ventana <= 0;
            dentro <= 1'b0;
            for (int i = 0; i < 9; i++) begin
                reg [BPP - 1:0] w;
                w = ventana[i*BPP +: BPP];
                if (i == 3) begin
                    w <= pix_e;
                end else begin
                    w <= 0;
                end
            end
            dentro <= 1'b1;
        end
    end

    // Si no hay salida nueva, no hacer nada
    if (!sof_e) begin
        val_s <= val_s;
        sof_s <= sof_s;
    end
    // Sino, calcular el gradiente y las salidas
    else begin
        reg [BPP - 1:0] max_w, min_w;
        for (int i = 0; i < 9; i++) begin
            reg [BPP - 1:0] w;
            w = ventana[i*BPP +: BPP];
            if (i == 3) begin
                max_w <= w;
                min_w <= w;
            end else begin
                if (w > max_w) begin
                    max_w <= w;
                end else if (w < min_w) begin
                    min_w <= w;
                end
            end
        end
        val_s <= 1'b1;
        sof_s <= 1'b1;
        pix_s <= max_w - min_w;
    end
end

// Módulo ventana3x3 ya existente
ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana_i (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),
    .val_s(),
    .sof_s(),
    .dentro(dentro),
    .ventana(ventana)
);

endmodule
