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

parameter ANCHO = 160;
parameter D = 16;
parameter DW = $clog2(D);

reg [7:0] img_izq, img_der;

reg [DW-1:0] coste;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    img_izq <= 'b0;
    img_der <= 'b0;
    coste <= 'b0;
  end else if (val_e && sof_e) begin
    for (int i = 0; i < ANCHO; i++) begin
      if (izq_e[i] != 8'h00) begin
        img_izq[2*i+1:2*i] <= izq_e[i];
      end
    end

    for (int i = 0; i < ANCHO; i++) begin
      if (der_e[i] != 8'h00) begin
        img_der[2*i+1:2*i] <= der_e[i];
      end
    end

    reg [7:0] centro;
    reg [3:0] n;
    reg [DW-1:0] c_codigo;

    for (int r = 0; r < 3; r++) begin
      for (int q = 0; q < 3; q++) begin
        if ((r != 1) || (q != 1)) begin
          reg [7:0] v;
          v[2*r+1:2*r] <= img_izq[2*(q-1)+1:2*(q-1)];
          v[2*q+1:2*q] <= img_der[2*(r-1)+1:2*(r-1)];
          c_codigo |= (v < centro) << n;
          n = n + 1;
        end
      end
    end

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

    val_s <= 1;
    sof_s <= 1;
    dentro_s <= 1;
    disp_s <= coste;
    coste_s <= coste[3:0];
  end
end

endmodule
