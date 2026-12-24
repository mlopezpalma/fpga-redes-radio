module cordic #(parameter W = 16, parameter ITER = 16, parameter G = 4)
               (
                 input  wire clk,
                 input  wire rst,
                 input  wire [W-1:0] x_ent,
                 input  wire [W-1:0] y_ent,
                 input  wire [W-1:0] z_ent,
                 output reg [W+2*G-1:0] x_sal,
                 output reg [W+2*G-1:0] y_sal,
                 output reg [W-1:0] z_sal,
                 output reg val_ent,
                 output reg val_sal
               );

  // Estados de la máquina de estados (una por iteración)
  enum logic [3:0] {IDLE, ROTAR} estado;

  // Inicialización de los registros
  reg [W+2*G-1:0] x_reg;
  reg [W+2*G-1:0] y_reg;
  reg [W-1:0] z_reg;
  reg [W-1:0] crec_reg;

  // Inicialización de los flags
  reg val_sal_reg;

  // Comportamiento del módulo
  always @(posedge clk) begin
    if (rst)
      estado <= IDLE;
    else begin
      case (estado)
        IDLE:
          begin
            x_reg <= '0;
            y_reg <= '0;
            z_reg <= z_ent << G;
            crec_reg <= 2'd1; // Crecimiento inicial
            val_sal_reg <= 0;
            estado <= ROTAR;
          end

        ROTAR:
          begin
            logic [W+2*G-1:0] x_nuevo;
            logic [W+2*G-1:0] y_nuevo;

            // Rotación en modo rotación, segmentado, una etapa por iteración
            for (int i = 0; i < 16; i++) begin
              if (z_reg >= 2**(W-G)) begin
                x_nuevo = -x_ent;
                y_nuevo = -y_ent;
                z_reg[W-1:0] <= z_ent << G;
              end else begin
                x_nuevo = (x_ent + (y_reg >> crec_reg)) << G;
                y_nuevo = (y_ent - (x_reg >> crec_reg)) << G;
                z_reg[W-1:0] <= z_ent;

                // Redondear a W bits
                x_nuevo[2*G+W-1:W] <= 0;
                y_nuevo[2*G+W-1:W] <= 0;
              end

              crec_reg <= crec_reg << 1;

              // Redondear a W bits
              x_nuevo[W+2*G-1:W] <= 0;
              y_nuevo[W+2*G-1:W] <= 0;

              x_reg <= x_nuevo;
              y_reg <= y_nuevo;

              val_sal_reg <= 1;

              if (i == 15) begin
                // Redondear a W bits
                z_sal[W-1:0] <= z_reg[W-1:0];

                x_sal[W+2*G-1:W] <= x_reg[W+2*G-1:W];
                y_sal[W+2*G-1:W] <= y_reg[W+2*G-1:W];

                val_ent <= 0;
              end
            end

            if (z_reg >= 2**(W-G)) begin
              x_reg[2*G+W-1:W] <= -x_ent;
              y_reg[2*G+W-1:W] <= -y_ent;
              z_reg[W-1:0] <= z_ent << G;
            end

            crec_reg <= 2'd1; // Crecimiento inicial
          end
      endcase
    end
  end

  assign x_sal = x_reg;
  assign y_sal = y_reg;
  assign z_sal = z_reg;

endmodule
