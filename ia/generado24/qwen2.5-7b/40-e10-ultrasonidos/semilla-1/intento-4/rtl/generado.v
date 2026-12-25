module ultrasonidos #(parameter T_DISP=10, parameter PERIODO=60, parameter TMAX=25, parameter M=3478917, parameter S=20) (input clk, rst, output reg disparo, output reg val_sal, output reg [15:0] dist_mm, input eco);
  reg [31:0] ciclo;
  reg [31:0] tiempo_disp;
  reg [31:0] tiempo_medida;
  reg [31:0] ciclos_echo;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      disparo <= 0;
      val_sal <= 0;
      dist_mm <= 0;
      ciclo <= 0;
      tiempo_disp <= 0;
      tiempo_medida <= 0;
      ciclos_echo <= 0;
    end else begin
      // Disparo del ultrasonido
      if (ciclo < T_DISP) begin
        disparo <= 1;
        ciclo <= ciclo + 1;
      end else begin
        disparo <= 0;
        ciclo <= 0;

        // Inicio de la medición
        if (tiempo_medida == PERIODO && eco == 1) begin
          tiempo_medida <= 0;
          ciclos_echo <= 0;
          val_sal <= 1;
        end else if (eco == 1) begin
          ciclos_echo <= ciclos_echo + 1;
          tiempo_medida <= tiempo_medida + 1;
        end else if (ciclos_echo > 0 && eco == 0) begin
          tiempo_medida <= tiempo_medida + 1;
          if (tiempo_medida >= PERIODO) begin
            val_sal <= 0;
            dist_mm <= (ciclos_echo * M) >> S;
            if (dist_mm == TMAX * M >> S) dist_mm <= 16'hFFFF;
          end
        end else if (tiempo_medida < PERIODO && eco == 0) begin
          tiempo_medida <= tiempo_medida + 1;
        end
      end
    end
  end
endmodule
