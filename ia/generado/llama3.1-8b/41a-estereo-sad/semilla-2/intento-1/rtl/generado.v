module estereo_sad(
  input clk,
  input rst,
  input [ANCHO-1:0] izq_e,
  input [ANCHO-1:0] der_e,
  output reg val_s,
  output reg sof_s,
  output reg dentro_s,
  output reg [D-1:0] disp_s,
  output reg [D-1:0] sad_s
);

  wire [BPP-1:0] izq, der;
  assign izq = izq_e[BPP-1:0];
  assign der = der_e[BPP-1:0];

  wire ventana_valida;
  assign ventana_valida = (izq_e != 0) & (der_e != 0);

  reg [D-1:0] costes [ANCHO-2*D+1:0][ANCHO-2*D+1:0];
  reg [$clog2(D)-1:0] argmin;
  wire [$clog2(D)-1:0] min_index;

  always @(posedge clk) begin
    if (rst) begin
      val_s <= 0;
      sof_s <= 0;
      dentro_s <= 0;
      disp_s <= 0;
      sad_s <= 0;
      for (int i = 0; i < ANCHO-2*D+1; i++) begin
        for (int j = 0; j < ANCHO-2*D+1; j++) begin
          costes[i][j] <= -1;
        end
      end
    end else if (val_e) begin
      val_s <= 1;
      sof_s <= sof_e;
      dentro_s <= ((izq_e >= 2) & (der_e >= D+1));
      argmin <= 0;
      min_index <= 0;

      for (int d = 0; d < D; d++) begin
        reg [ANCHO-1:0] ad;
        ad[der_e+d] <= izq_e ^ der_e[d];
        reg [ANCHO-2*D+1:0][ANCHO-2*D+1:0] s;
        s <= 0;
        for (int y = 0; y < ANCHO-d; y++) begin
          for (int x = 0; x < ANCHO-d; x++) begin
            if ((x >= d) & (y >= D)) begin
              reg [ANCHO-2*D+1:0] caja;
              caja <= s[y][x+d] - s[y-D][x+d] - s[y][x-D+d] + s[y-D][x-D+d];
              costes[x-d+y*ANCHO][y+d] <= (caja + ad[y+d]);
            end
          end
        end
      end

      for (int d = 0; d < D; d++) begin
        if (costes[min_index][d] >= 0) begin
          argmin <= d;
          min_index <= costes[min_index][d];
        end
      end

      disp_s <= argmin;
      sad_s <= min_index;

    end else begin
      val_s <= 0;
      sof_s <= 0;
      dentro_s <= 0;
      disp_s <= 0;
      sad_s <= 0;
    end
  end

endmodule
