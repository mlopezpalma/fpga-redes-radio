module gauss5 #(parameter ANCHO = 160, BPP = 8) (
    input clk,
    input rst,
    input val_e,
    input [BPP-1:0] pix_e,
    output reg signed [(2*BPP+4):0] val_s,
    output sof_s,
    output reg signed [(BPP-1):0] pix_s
);

// Definición de la memoria de 5 líneas por columna
reg signed [4*BPP:0] mem [ANCHO-1:0];

// Definición de los registros para las sumas verticales
reg signed [2*BPP+4:0] suma_v [4:0];

initial begin
    for (int i = 0; i < ANCHO; i++) mem[i] <= {4{0}};
end

always @(posedge clk)
begin
    if (rst) begin
        val_s <= 'b0;
        sof_s <= 1'b0;
        pix_s <= 'b0;
    end else if (val_e && !sof_s) begin
        // Escribir en el registro de sumas verticales anterior
        suma_v[1] <= suma_v[2];
        suma_v[2] <= suma_v[3];
        suma_v[3] <= suma_v[4];

        // Escribir en la memoria
        mem[pix_e[ANCHO-1:0]] <= {pix_e, 4{0}};
    end
end

always @(posedge clk)
begin
    if (rst) begin
        val_s <= 'b0;
        sof_s <= 1'b0;
        pix_s <= 'b0;
    end else if (val_e && !sof_s) begin
        // Leer de la memoria y calcular las sumas verticales
        for (int i = 0; i < ANCHO; i++) begin
            suma_v[4] <= {mem[i][4*BPP-1:4*BPP-BPP], 2*BPP{0}};
            suma_v[3] <= suma_v[4];
            suma_v[2] <= suma_v[3] + mem[i][4*BPP-1:4*BPP-BPP];
            suma_v[1] <= suma_v[2] + mem[i][4*BPP-2:4*BPP-2-BPP];
            suma_v[0] <= suma_v[1] + mem[i][4*BPP-3:4*BPP-3-BPP];

            // Calcular la salida del píxel
            if (i >= 4) begin
                val_s <= {suma_v[0], 2{0}};
                sof_s <= 1'b1;
                if (pix_e[ANCHO-1:0] == i) begin
                    pix_s <= suma_v[0][BPP-1:0];
                end
            end
        end
    end
end

endmodule
