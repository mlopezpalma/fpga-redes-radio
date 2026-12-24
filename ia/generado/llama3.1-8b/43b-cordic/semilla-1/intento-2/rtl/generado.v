// Módulo para el CORDIC en modo rotación.
module cordic (
  input  wire clk, rst,
  output reg val_ent, val_sal,
  input  [W-1:0] x_ent, y_ent, z_ent,
  output [W+2-1:0] x_sal, y_sal, z_sal
);

  // Constantes.
  localparam W = 16;
  localparam ITER = 16;
  localparam G = 4;

  // Variables internas.
  reg [(W + 2 + G - 1):0] x_int, y_int, z_int;
  reg [(W + 2 * G - 1):0] x_ext, y_ext;
  reg [G-1:0] crec, guar;

  // Inicialización.
  initial begin
    // Redondeo al inicializar.
    guar = (1 << (G - 1)) - 1;
  end

  // Función para calcular la tabla de arcotangentes.
  function [31:0] atan32 (input integer i);
    case (i)
      0: atan32 = 32'd0;
      1: atan32 = 32'd135;
      2: atan32 = 32'd292;
      3: atan32 = 32'd429;
      4: atan32 = 32'd655;
      default: atan32 = 32'd0;
    endcase
  endfunction

  // Procesos.
  always @(posedge clk) begin
    if (rst) begin
      val_ent <= 0;
      x_int <= '0;
      y_int <= '0;
      z_int <= '0;
    end else begin
      // Valor de entrada.
      val_ent <= 1;

      // Prerrotación si |z| ≥ π/2.
      if (|(z_ent >> ((W + G - 1)))) begin
        x_int <= -(x_ent << G);
        y_int <= -(y_ent << G);
        z_int <= z_ent;
      end else begin
        // Cálculo de la etapa actual.
        x_ext <= x_ent << (G + 2);
        y_ext <= y_ent << (G + 2);

        for (int i = ITER - 1; i >= 0; i--) begin
          // Calcula el ángulo actual.
          integer atan32_i;
          assign atan32_i = $signed(atan32(i));

          if (z_int >= 0) begin
            x_int <= x_ext - (y_ext >> i);
            y_int <= y_ext + (x_ext >> i);
            z_int <= z_int - atan32_i;
          end else begin
            x_int <= x_ext + (y_ext >> i);
            y_int <= y_ext - (x_ext >> i);
            z_int <= z_int + atan32_i;
          end

          // Redondeo.
          x_int <= {1'b0, x_int[(W+G-1):1]};
          y_int <= {1'b0, y_int[(W+G-1):1]};
          z_int <= {guar, z_int[G-1:0]};

          // Actualiza los valores internos.
          x_ext <= x_int << (G + 2);
          y_ext <= y_int << (G + 2);

        end

      end
    end

    // Valor de salida.
    val_sal <= 1;
    x_sal <= {guar, x_int[(W+G-1):0]};
    y_sal <= {guar, y_int[(W+G-1):0]};
    z_sal <= {guar, z_int[G-1:0]};

  end

endmodule
