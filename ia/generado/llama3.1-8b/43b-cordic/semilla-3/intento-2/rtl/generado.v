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
            case (z_reg)
              // Prerrotación de π si |z| ≥ π/2
              {(2**G)-1:0}, {(2**W-1):0}:
                z_reg <= z_ent << G;

              default:
                begin
                  logic [W+2*G-1:0] x_nuevo;
                  logic [W+2*G-1:0] y_nuevo;
                  logic [W-1:0] z_nuevo;

                  // Rotación en modo rotación, segmentado, una etapa por iteración
                  // x e y llevan 2 bits de crecimiento y G de guarda, y redondeo al quitarlos
                  // z lleva G de guarda
                  x_nuevo = (x_ent + (y_reg >> crec_reg)) << G;
                  y_nuevo = (y_ent - (x_reg >> crec_reg)) << G;
                  z_nuevo = z_ent;

                  // Redondear a W bits
                  x_nuevo[2*G+W-1:W] <= 0;
                  y_nuevo[2*G+W-1:W] <= 0;
                  z_nuevo[W-1:0] <= z_nuevo[W-1:0];

                  crec_reg <= crec_reg << 1;

                  // Redondear a W bits
                  x_nuevo[W+2*G-1:W] <= 0;
                  y_nuevo[W+2*G-1:W] <= 0;
                  z_nuevo[W-1:0] <= z_nuevo[W-1:0];

                  val_sal_reg <= 1;

                  // Redondear a W bits
                  x_sal[W+2*G-1:W] <= x_nuevo[W+2*G-1:W];
                  y_sal[W+2*G-1:W] <= y_nuevo[W+2*G-1:W];
                  z_sal[W-1:0] <= z_nuevo[W-1:0];

                  if (z_reg >= 2**(W-G)) begin
                    x_reg[2*G+W-1:W] <= -x_ent;
                    y_reg[2*G+W-1:W] <= -y_ent;
                    z_reg[W-1:0] <= z_ent << G;
                  end

                  crec_reg <= 2'd1; // Crecimiento inicial
                end
            endcase
          end
      endcase
    end
  end

  assign x_sal = x_reg;
  assign y_sal = y_reg;
  assign z_sal = z_reg;

endmodule
