module estereo_sad(
  input  wire        clk,
  input  wire        rst,

  // Entradas
  input  wire [7:0]  izq_e,
  input  wire [7:0]  der_e,
  input  wire        sof_e,
  input  wire        val_e,

  // Salidas
  output reg         dentro_s,
  output reg [15:0]  disp_s,
  output reg [15:0]  sad_s,
  output reg         sof_s,

  parameter ANCHO = 160;
  parameter BPP    = 8;
  parameter D      = 16
);

  // Registros para el cálculo de la ventana
  reg [BPP-1:0] izq_reg, der_reg;

  // Árbol binario para encontrar el d más pequeño con SAD menor
  reg [D-1:0] d_min;
  wire [D-1:0] d_min_next;

  // Ventana de 3x3 y su suma absoluta
  wire [(BPP*3)-1:0] ventana;
  wire [(BPP*3)-1:0] sad;

  // Máxima disparidad en cada columna
  reg [D-1:0] max_d;
  wire [D-1:0] max_d_next;

  // Índice del píxel de menor SAD (d más pequeño)
  reg [$clog2(D)-1:0] idx_min;
  wire [$clog2(D)-1:0] idx_min_next;

  // Entrada y salida de la ventana
  reg [BPP-1:0] izq, der;

  assign dentro_s = (izq_reg >= 2) && (max_d >= D + 1);

  // Comenzar con el píxel inicial
  always @(posedge clk)
    if (rst == 1'b1) begin
      d_min <= 0;
      max_d <= 0;
      idx_min <= 0;
      izq_reg <= 'b0;
      der_reg <= 'b0;
    end else if (val_e == 1'b1) begin
      izq <= izq_e;
      der <= der_e;
    end

  // Cálculo de la ventana y su suma absoluta
  always @(posedge clk)
    if (rst == 1'b1) begin
      ventana <= 'b0;
      sad <= 'b0;
    end else if (val_e == 1'b1) begin
      ventana = {izq_reg, izq_reg, der_reg, der_reg};
      sad = ventana[BPP*2+3-1:BPP*2];
    end

  // Árbol binario para encontrar el d más pequeño con SAD menor
  always @(posedge clk)
    if (rst == 1'b1) begin
      d_min_next <= 0;
    end else if (val_e == 1'b1) begin
      d_min_next = d_min + 1;
      for (int i = D-2; i >= 0; i--) begin
        if (sad[D-1-i] < sad[d_min_next[i+1]]) begin
          d_min_next[i] = D-1-i;
        end else begin
          d_min_next[i] = d_min_next[i+1];
        end
      end
      d_min <= d_min_next;
    end

  // Máxima disparidad en cada columna
  always @(posedge clk)
    if (rst == 1'b1) begin
      max_d_next <= 0;
    end else if (val_e == 1'b1) begin
      for (int i = D-2; i >= 0; i--) begin
        if (sad[D-1-i] > sad[max_d_next[i+1]]) begin
          max_d_next[i] = D-1-i;
        end else begin
          max_d_next[i] = max_d_next[i+1];
        end
      end
      max_d <= max_d_next;
    end

  // Índice del píxel de menor SAD (d más pequeño)
  always @(posedge clk)
    if (rst == 1'b1) begin
      idx_min <= 0;
    end else if (val_e == 1'b1) begin
      for (int i = D-2; i >= 0; i--) begin
        if (sad[D-1-i] < sad[idx_min_next[i+1]]) begin
          idx_min_next[i] = D-1-i;
        end else begin
          idx_min_next[i] = idx_min_next[i+1];
        end
      end
      idx_min <= idx_min_next;
    end

  // Salidas
  always @(posedge clk)
    if (rst == 1'b1) begin
      sof_s <= 0;
      dentro_s <= 0;
      disp_s <= 0;
      sad_s <= 0;
    end else if (val_e == 1'b1) begin
      sof_s = sof_e;
      if (d_min == idx_min) begin
        dentro_s = 1'b1;
        disp_s = d_min * BPP;
        sad_s = sad[idx_min];
      end else begin
        dentro_s = 0;
        disp_s = 0;
        sad_s = 0;
      end
    end

endmodule
