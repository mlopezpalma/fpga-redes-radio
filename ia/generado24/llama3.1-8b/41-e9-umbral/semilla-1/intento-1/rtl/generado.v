module estereo_umbral #(
  parameter ANCHO = 160,
  parameter D = 16,
  parameter DW = $clog2(D),
  parameter UMBRAL = 300
) (
  input clk,
  input rst,
  input val_e,
  input sof_e,
  input [7:0] izq_e,
  input [7:0] der_e,
  output reg val_s,
  output reg sof_s,
  output reg fiable_s,
  output reg [DW-1:0] disp_s,
  output wire [11:0] sad_s
);

reg [D-1:0] izq_reg, der_reg;
reg [DW-1:0] min_sad;

always @(posedge clk) begin
  if (rst) begin
    val_s <= 0;
    sof_s <= 0;
    fiable_s <= 0;
    disp_s <= 0;
    sad_s <= 12'h000;
  end else if (val_e) begin
    izq_reg <= der_e;
    der_reg <= izq_e;
  end

  if (sof_e) min_sad <= D-1'd31;

  always @* begin
    // Calcula la SAD mínima en cada píxel de entrada
    reg [11:0] sad = estereo_sad #(.ANCHO(ANCHO), .D(D)) (
      .clk(clk),
      .rst(rst),
      .val_e(val_e),
      .sof_e(sof_e),
      .izq_e(izq_reg),
      .der_e(der_reg),
      .sad(sad_s)
    );
  end

  always @* begin
    // Compara la SAD mínima con el umbral de confianza
    if (min_sad < UMBRAL) begin
      fiable_s <= 0;
      disp_s <= 0;
    end else begin
      fiable_s <= 1;
      disp_s <= min_sad;
    end

    // Actualiza la salida cuando se haya procesado un píxel completo
    if (sof_e && val_e) begin
      sof_s <= 1;
      val_s <= 0;
    end else if (!val_e && sof_e) begin
      sof_s <= 0;
      val_s <= 1;
    end
  end
end

// Módulo de SAD estéreo con ventana 3x3
module estereo_sad #(
  parameter ANCHO = 160,
  parameter D = 16
) (
  input clk,
  input rst,
  input val_e,
  input sof_e,
  input [7:0] izq_e,
  input [7:0] der_e,
  output reg [11:0] sad_s
);

reg [D-1:0] izq_reg, der_reg;
reg [DW-1:0] min_sad;

always @(posedge clk) begin
  if (rst) begin
    izq_reg <= 0;
    der_reg <= 0;
  end else if (val_e) begin
    izq_reg <= der_e;
    der_reg <= izq_e;
  end

  always @* begin
    // Calcula la SAD mínima en cada píxel de entrada
    reg [11:0] sad = 12'h000;

    for (genvar i = -1; i <= 1; i++) begin
      for (genvar j = -1; j <= 1; j++) begin
        if ((i == 0) && (j == 0)) continue;
        reg [7:0] izq_p, der_p;
        izq_p = izq_reg + {8'd0, i*16};
        der_p = der_reg + {8'd0, j*16};

        // Calcula la SAD para cada píxel de entrada
        reg [11:0] sad_p = estereo_sad #(.ANCHO(ANCHO), .D(D)) (
          .clk(clk),
          .rst(rst),
          .val_e(val_e),
          .sof_e(sof_e),
          .izq_e(izq_p),
          .der_e(der_p),
          .sad(sad_s)
        );

        // Actualiza la SAD mínima
        if (sad_p < sad) begin
          sad <= sad_p;
        end
      end
    end

    // Actualiza la salida cuando se haya procesado un píxel completo
    if (sof_e && val_e) begin
      sof_s <= 1;
      val_s <= 0;
    end else if (!val_e && sof_e) begin
      sof_s <= 0;
      val_s <= 1;
    end
  end
end

// Módulo de SAD estéreo con ventana 3x3 (versión simplificada)
module estereo_sad_33a #(
  parameter ANCHO = 160,
  parameter D = 16
) (
  input clk,
  input rst,
  input val_e,
  input sof_e,
  input [7:0] izq_e,
  input [7:0] der_e,
  output reg [11:0] sad_s
);

reg [D-1:0] izq_reg, der_reg;
reg [DW-1:0] min_sad;

always @(posedge clk) begin
  if (rst) begin
    izq_reg <= 0;
    der_reg <= 0;
  end else if (val_e) begin
    izq_reg <= der_e;
    der_reg <= izq_e;
  end

  always @* begin
    // Calcula la SAD mínima en cada píxel de entrada
    reg [11:0] sad = 12'h000;

    for (genvar i = -1; i <= 1; i++) begin
      for (genvar j = -1; j <= 1; j++) begin
        if ((i == 0) && (j == 0)) continue;
        reg [7:0] izq_p, der_p;
        izq_p = izq_reg + {8'd0, i*16};
        der_p = der_reg + {8'd0, j*16};

        // Calcula la SAD para cada píxel de entrada
        reg [11:0] sad_p = estereo_sad_33a #(.ANCHO(ANCHO), .D(D)) (
          .clk(clk),
          .rst(rst),
          .val_e(val_e),
          .sof_e(sof_e),
          .izq_e(izq_p),
          .der_e(der_p),
          .sad(sad_s)
        );

        // Actualiza la SAD mínima
        if (sad_p < sad) begin
          sad <= sad_p;
        end
      end
    end

    // Actualiza la salida cuando se haya procesado un píxel completo
    if (sof_e && val_e) begin
      sof_s <= 1;
      val_s <= 0;
    end else if (!val_e && sof_e) begin
      sof_s <= 0;
      val_s <= 1;
    end
  end
end

endmodule
