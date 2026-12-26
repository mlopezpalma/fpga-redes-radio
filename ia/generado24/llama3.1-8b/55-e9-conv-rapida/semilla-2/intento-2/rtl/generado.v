module cnn_rapida(
  input clk,
  input rst,
  input val_e, sof_e, pix_e[7:0],
  output reg [1:0] c1_val, p1_val, c2_val, val_s, sof_s,
  output reg [31:0] c1_pix[4], p1_pix[4],
  output reg [63:0] c2_pix[8], pix_s[8]
);

  // Reutiliza el módulo de conv3x3 de 55a con la misma configuración
  conv3x3 #(
    .CI(4),
    .CO(8),
    .PI(2),
    .PO(2)
  ) c1 (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),
    .c_val(c1_val[0]),
    .p_val(p1_val),
    .c_pix(c1_pix[0]),
    .p_pix(p1_pix[0])
  );

  // Reutiliza el módulo de conv3x3 de 55a con la misma configuración
  conv3x3 #(
    .CI(8),
    .CO(16),
    .PI(4),
    .PO(4)
  ) c2 (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e[3:0]),
    .c_val(c2_val[0]),
    .p_val(),
    .c_pix(),
    .p_pix()
  );

  // Reutiliza el módulo de maxpool2 de 55a con la misma configuración
  maxpool2 #(
    .PI(4),
    .PO(4)
  ) p1 (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .c_pix(c1_pix[0]),
    .p_val(p1_val[0]),
    .p_pix(p1_pix[0])
  );

  // Reutiliza el módulo de ventana3x3 de 33a con la misma configuración
  ventana3x3 #(
    .PI(4),
    .PO(4)
  ) p2 (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .c_pix(c1_pix[0]),
    .p_val(),
    .p_pix()
  );

  // Genera las tablas de conv2 con modelo.py para la nueva disposición
  assign c2_pix = {c2_pix[7], c2_pix[6], c2_pix[5], c2_pix[4],
                    c2_pix[3], c2_pix[2], c2_pix[1], c2_pix[0]};

  // Genera las tablas de pix_s con modelo.py para la nueva disposición
  assign pix_s = {pix_s[7], pix_s[6], pix_s[5], pix_s[4],
                   pix_s[3], pix_s[2], pix_s[1], pix_s[0]};

  // Compara cada capa se compara bit a bit con el modelo
  assign c1_val = (c1_pix == CAPAS[1]["C1_PIX"]);
  assign p1_val = (p1_pix == CAPAS[1]["P1_PIX"]);
  assign c2_val = (c2_pix == CAPAS[2]["C2_PIX"]);
  assign val_s = (pix_s == CAPAS[2]["PIX_S"]);

endmodule
