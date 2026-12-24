module ventana3x3 #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input  clk,         // reloj
    input  rst,         // reset
    input  val_e,       // valor de entrada (1: píxel)
    input  sof_e,       // fin de imagen (1: primer píxel)
    input [BPP-1:0] pix_e[BPP],  // píxel de entrada (BPP bits)
    output val_s,       // valor de salida (1: ventana completa)
    output sof_s,       // fin de ventana (1: última ventana)
    output dentro,      // dentro (1: ventana entera en la imagen)
    output [9*BPP-1:0] ventana  // ventana deslizante
);

reg [2*BPP-1:0] memoria[ANCHO];
reg [BPP-1:0] pix_act[BPP];  // píxel actual (BPP bits)

wire val_s_int;  // valor de salida interno
wire sof_s_int;  // fin de ventana interno
wire dentro_int;  // dentro interno

reg [9*BPP-1:0] ventana_reg;  // ventana deslizante registrada

always @(posedge clk) begin
    if (rst) begin
        val_s = 0;
        sof_s = 0;
        dentro = 0;
        ventana[9*BPP-1:0] = 0;
    end else begin
        if (val_e) begin
            if (!sof_e) begin
                // píxel nuevo, leer memoria y actualizar ventana
                for (int i = 0; i < BPP; i++)
                    pix_act[i] <= pix_e[i];
                for (int i = ANCHO-1; i >= 0; i--)
                    memoria[i] <= memoria[i+1];
                memoria[ANCHO-1][BPP-1:0] <= pix_act[BPP-1:0];  // leer píxel actual
            end else begin
                // fin de imagen, avanzar ventana
                sof_s_int = 1;
                val_s_int = 1;
            end
        end else begin
            if (sof_e) begin
                // no hay píxeles nuevos, seguir con la ventana antigua
                val_s_int = 0;
                sof_s_int = 0;
            end
        end
    end

    // actualizar ventana registrada
    if (!val_e || sof_e) begin
        dentro_int <= ((ANCHO-1 >= 2) && (memoria[ANCHO-3][BPP-1:0] != 0));
    end else begin
        for (int i = 0; i < 9*BPP; i++)
            ventana_reg[i] <= memoria[(ANCHO-2+i/BPP)/BPP][i%BPP];
        dentro_int <= ((ANCHO-1 >= 2) && (memoria[ANCHO-3][BPP-1:0] != 0));
    end
end

assign val_s = val_s_int;
assign sof_s = sof_s_int;
assign dentro = dentro_int;

always @(posedge clk) begin
    if (!val_e || sof_e) begin
        // no hay píxeles nuevos, mantener ventana antigua registrada
        ventana[9*BPP-1:0] <= ventana_reg;
    end else begin
        // actualizar ventana deslizante
        for (int i = 0; i < 9*BPP; i++)
            ventana[i] <= memoria[(ANCHO-2+i/BPP)/BPP][i%BPP];
    end
end

reg [9*BPP-1:0] ventana_reg_int;

always @(posedge clk) begin
    if (!val_e || sof_e) begin
        // no hay píxeles nuevos, mantener ventana antigua registrada
        ventana_reg_int <= ventana_reg;
    end else begin
        // actualizar ventana deslizante registrada internamente
        for (int i = 0; i < 9*BPP; i++)
            ventana_reg_int[i] <= memoria[(ANCHO-2+i/BPP)/BPP][i%BPP];
    end
end

assign ventana[9*BPP-1:0] = ventana_reg_int;

endmodule
