module media2 #(
  parameter ANCHO = 26,
  parameter C = 4
) (
  input clk,
  input rst,
  input val_e,
  input sof_e,
  input [8*C-1:0] pix_e,
  output reg val_s,
  output reg sof_s,
  output reg [8*C-1:0] pix_s
);

// Memoria de media línea
reg [(ANCHO+3)*C-1:0][7:0] memoria_media;

always @(posedge clk) begin
  if (rst) begin
    // Reset a cero
    for (int i = 0; i < ANCHO*C; i++) begin
      memoria_media[i] <= '0;
    end
  end else begin
    // Actualiza la memoria de media línea
    if (val_e) begin
      // Línea par, suma horizontal
      if ((pix_e[9:0] + pix_e[11:2]) != 0) begin
        for (int i = 0; i < ANCHO*C; i++) begin
          memoria_media[i] <= memoria_media[i] + {pix_e[8*i+7:C-1], pix_e[8*i+C-1]};
        end
      end
    end
  end
end

// Procesa los píxeles de entrada
always @(posedge clk) begin
  if (rst) begin
    // Reset a cero
    val_s <= '0;
    sof_s <= '0;
    pix_s <= '0;
  end else begin
    // Verifica si se trata del primer píxel de la imagen
    if (sof_e) begin
      sof_s <= 1;
    end

    // Calcula el valor medio para cada canal
    if (val_e) begin
      val_s <= '1;

      for (int i = 0; i < C; i++) begin
        int j = ANCHO-2 + (ANCHO+3)*i;
        pix_s[8*i+C-1] <= memoria_media[j][7];
        pix_s[8*i+C-2] <= memoria_media[j][6];

        // Calcula el valor medio para cada canal
        if (i < C-1) begin
          int k = 0 + (ANCHO+3)*i;
          pix_s[8*i+C-1] <= (pix_e[8*C-1-k*8] + memoria_media[k][7] + 2) >> 2;
          pix_s[8*i+C-2] <= (pix_e[8*C-2-k*8] + memoria_media[k][6] + 2) >> 2;
        end
      end

      // Ultimo canal
      if (C > 1) begin
        int k = ANCHO-2 + (ANCHO+3)*(C-1);
        pix_s[8*C-1] <= (pix_e[k*8] + memoria_media[k][7] + 2) >> 2;
      end
    end
  end
end

// Calcula la dirección de la memoria para cada canal
genvar i, j, k;

for (i = 0; i < C; i++) begin
  int j = ANCHO-2 + (ANCHO+3)*i;
  int k = 0 + (ANCHO+3)*i;

  if (i < C-1) begin
    pix_s[8*i+C-1] <= (pix_e[8*C-1-k*8] + memoria_media[k][7] + 2) >> 2;
    pix_s[8*i+C-2] <= (pix_e[8*C-2-k*8] + memoria_media[k][6] + 2) >> 2;
  end

  // Ultimo canal
  if (C > 1 && i == C-1) begin
    int k = ANCHO-2 + (ANCHO+3)*(C-1);
    pix_s[8*C-1] <= (pix_e[k*8] + memoria_media[k][7] + 2) >> 2;
  end
end

endmodule
