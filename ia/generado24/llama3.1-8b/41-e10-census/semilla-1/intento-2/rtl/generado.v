// estereo_census.v
module estereo_census (
  input clk,
  input rst,
  input val_e,
  input sof_e,
  input [7:0] izq_e,
  input [7:0] der_e,
  output val_s,
  output sof_s,
  output dentro_s,
  output reg [DW-1:0] disp_s,
  output reg [3:0] coste_s
);

// Definición de constantes
parameter ANCHO = 160;
parameter D = 16;
parameter DW = $clog2(D);

// Definición de entradas y salidas
reg [7:0] img_izq, img_der;

reg [DW-1:0] coste;

// Definición del árbol de mínimos
module min_tree (
  input [3:0] a,
  input [3:0] b,
  output [3:0] c
);

  assign c = (a < b) ? a : b;

endmodule

// Definición del módulo estereo_census
always @(posedge clk or posedge rst) begin
  if (rst) begin
    img_izq <= 'b0;
    img_der <= 'b0;
    coste <= 'b0;
  end else if (val_e && sof_e) begin
    // Procesamiento de la imagen izquierda
    for (int i = 0; i < ANCHO; i++) begin
      if (izq_e[i] != 8'h00) begin
        img_izq[2*i+1:2*i] <= izq_e[i];
      end
    end

    // Procesamiento de la imagen derecha
    for (int i = 0; i < ANCHO; i++) begin
      if (der_e[i] != 8'h00) begin
        img_der[2*i+1:2*i] <= der_e[i];
      end
    end

    // Cálculo del código census
    reg [7:0] centro;
    reg [3:0] n;
    reg [DW-1:0] c_codigo;
    for (int r = 0; r < 3; r++) begin
      for (int q = 0; q < 3; q++) begin
        if ((r, q) != (1, 1)) begin
          reg [7:0] v;
          v[2*r+1:2*r] <= img_izq[2*(q-1)+1:2*(q-1)];
          v[2*q+1:2*q] <= img_der[2*(r-1)+1:2*(r-1)];
          c_codigo |= (v < centro) << n;
          n = n + 1;
        end
      end
    end

    // Cálculo del coste
    reg [3:0] pc;
    for (int i = 0; i < 256; i++) begin
      pc[i] <= $countz(bin'(i));
    end
    for (int y = 2; y < ANCHO-1; y++) begin
      for (int x = D+1; x < ANCHO-1; x++) begin
        reg [3:0] costes;
        for (int d = 0; d < D; d++) begin
          costes[d] <= pc[c_codigo[y][x] ^ c_codigo[y][x-d]];
        end
        coste <= $min(coste, costes);
      end
    end

    // Actualización de las salidas
    val_s <= 1;
    sof_s <= 1;
    dentro_s <= 1;
    disp_s <= coste;
    coste_s <= coste[3:0];
  end
end

// Definición del módulo min_tree
min_tree mt (
  .a(coste),
  .b(4'b0000),
  .c(coste)
);

endmodule
