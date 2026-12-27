module umbral_morfologia #(
  parameter ANCHO = 160,
  parameter BPP   = 8
) (
  input wire clk, rst,
  input wire val_e, sof_e, pix_e[BPP-1:0],
  input wire [BPP-1:0] umbral,
  input wire modo,
  output reg val_s, sof_s,
  output reg [BPP-1:0] pix_s
);
  localparam N = 9 * BPP;
  wire [N-1:0] ventana;
  wire dentro;

  window3x3 #(
    .ANCHO(ANCHO),
    .BPP(BPP)
  ) u_window (
    .clk(clk), .rst(rst),
    .val_e(val_e), .sof_e(sof_e), .pix_e(pix_e),
    .val_s(), .sof_s(), .dentro(dentro),
    .ventana(ventana)
  );

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      val_s <= 0;
      sof_s <= 0;
      pix_s <= 0;
    end else if (val_e) begin
      wire [8:0] b = {ventana[2*BPP+7:2*BPP], ventana[BPP+7:BPP], ventana[7:0]};
      if (modo == 1) begin // Erosión
        pix_s <= (b[8]) ? BPP'd255 : 4'b0;
      end else if (modo == 2) begin // Dilatación
        pix_s <= |b ? BPP'd255 : 4'b0;
      end else begin // Umbral central o modo 3
        pix_s <= b[4] ? BPP'd255 : 4'b0;
      end
      val_s <= ventana[N-1];
      sof_s <= ventana[N-1] & dentro;
    end
  end

endmodule
