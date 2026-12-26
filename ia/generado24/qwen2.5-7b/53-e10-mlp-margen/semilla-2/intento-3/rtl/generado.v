module mlp_margen #(
  parameter N0=784,
  parameter N1=32,
  parameter N2=10,
  parameter P=8,
  parameter WA=32
) (
  input wire clk,
  input wire rst,
  input wire ent_val,
  input wire [63:0] ent_dato,
  output reg listo,
  output reg [WA-1:0] val_sal,
  output reg [P-1:0] clase,
  output reg [WA-1:0] punt
);
  localparam WAI = WA + 1;
  wire [WAI-1:0] z1[N2];
  wire [WAI-1:0] z2[N1];
  reg [P-1:0] max_clase;
  reg [WA-1:0] max_punt;
  reg [P-1:0] sec_clase;
  reg [WA-1:0] sec_punt;

  // Red neuronal de dos capas
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      listo <= 0;
      val_sal <= 0;
      clase <= 0;
      punt <= 0;
    end else if (ent_val && !listo) begin
      // Capa oculta
      for (integer i = 0; i < N1; i = i + 1) begin
        z2[i] = ent_dato[63:56] * 256 + ent_dato[55:48] - 32768;
        if (i == 0) begin
          for (integer j = 0; j < N0; j = j + 1) begin
            z2[i] <= z2[i] + ent_dato[j*8+7:j*8] * 256 + ent_dato[j*8+6:j*8+3];
          end
        end else begin
          for (integer j = 0; j < N1; j = j + 1) begin
            z2[i] <= z2[i] + z2[j] * 256 + z2[j+1];
          end
        end
      end

      // Capa de salida
      for (integer i = 0; i < N2; i = i + 1) begin
        z1[i] = z2[0] * 256 + z2[1] - 32768;
        if (i == 0) begin
          for (integer j = 0; j < N1; j = j + 1) begin
            z1[i] <= z1[i] + z2[j+2] * 256 + z2[j+3];
          end
        end else begin
          for (integer j = 0; j < N2; j = j + 1) begin
            z1[i] <= z1[i] + z1[j] * 256 + z1[j+1];
          end
        end
      end

      // Calcular la clase y el puntaje
      max_clase <= 'd0;
      max_punt <= 'd-32768;
      for (integer i = 0; i < N2; i = i + 1) begin
        if (z1[i][WAI-1]) begin
          if (i == 0 || z1[max_clase][WAI-1] < z1[i][WAI-1]) begin
            max_punt <= z1[i];
            max_clase <= i;
          end else if (z1[max_clase][WAI-1] == z1[i][WAI-1]) begin
            max_clase <= {max_clase[P-2:0], 0};
          end
        end
      end

      // Calcular la segunda clase y el margen
      sec_clase <= 'd0;
      sec_punt <= 'd-32768;
      for (integer i = 0; i < N2; i = i + 1) begin
        if (z1[i][WAI-1]) begin
          if (i != max_clase && (sec_clase == 'd4'bx || z1[sec_clase][WAI-1] < z1[i][WAI-1])) begin
            sec_punt <= z1[i];
            sec_clase <= i;
          end else if (z1[sec_clase][WAI-1] == z1[i][WAI-1]) begin
            sec_clase <= {sec_clase[P-2:0], 0};
          end
        end
      end

      // Calcular el margen
      val_sal <= max_punt - sec_punt;
      clase <= max_clase;
      punt <= max_punt;

      listo <= 1;
    end else if (listo && ent_val) begin
      // Mantener el valor anterior
      val_sal <= val_sal;
      clase <= clase;
      punt <= punt;
    end
  end

endmodule
