// Convolución 3x3 programable en flujo sobre ventana3x3 de 33a.
//   suma = sum k[i] * w[i] (k con signo de 8 bits, w píxel de BPP bits)
//   pix_s = sat_0..2^BPP-1( ((suma + 2^(desp-1)) >>> desp) + sesgo )
// k[3r+c] pesa el píxel w[3r+c] de la ventana (r = 0 la línea más antigua,
// c = 0 la columna más antigua): con un núcleo simétrico, convolución y
// correlación son lo mismo. desp = 0 no redondea.
// Latencia: 6 ciclos de val_e a val_s. Fuera de la imagen da 0.
module convolucion #(
  parameter ANCHO = 160,
  parameter BPP = 8
) (
  input  wire              clk,
  input  wire              rst,
  input  wire              val_e,
  input  wire              sof_e,
  input  wire [BPP-1:0]    pix_e,
  input  wire [7:0]        k0, k1, k2, k3, k4, k5, k6, k7, k8,
  input  wire [3:0]        desp,     // bits que se desplaza la suma
  input  wire [BPP-1:0]    sesgo,    // se suma tras el desplazamiento
  output reg               val_s,
  output reg               sof_s,
  output reg  [BPP-1:0]    pix_s
);
  localparam P = BPP + 9;   // producto: píxel con signo (BPP+1) x 8 bits
  localparam A = P + 4;     // suma de nueve productos
  wire             vv, sv, dv;
  wire [9*BPP-1:0] v;
  ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) u_ventana (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e), .pix_e(pix_e),
    .val_s(vv), .sof_s(sv), .dentro(dv), .ventana(v));
  wire [71:0] k = {k8, k7, k6, k5, k4, k3, k2, k1, k0};
  // etapa 3: los nueve productos (un multiplicador o un DSP cada uno)
  reg signed [P-1:0] p [0:8];
  reg                v3, s3, d3;
  integer i;
  always @(posedge clk) begin
    for (i = 0; i < 9; i = i + 1)
      p[i] <= $signed({1'b0, v[i*BPP +: BPP]}) * $signed(k[i*8 +: 8]);
    v3 <= vv & ~rst; s3 <= sv; d3 <= dv;
  end
  // etapa 4: una suma por fila de la ventana
  reg signed [A-1:0] f0, f1, f2;
  reg                v4, s4, d4;
  always @(posedge clk) begin
    f0 <= p[0] + p[1] + p[2];
    f1 <= p[3] + p[4] + p[5];
    f2 <= p[6] + p[7] + p[8];
    v4 <= v3 & ~rst; s4 <= s3; d4 <= d3;
  end
  // etapa 5: la suma total y el medio bit menos significativo de redondeo
  wire signed [A-1:0] rnd = (desp == 4'd0) ? {A{1'b0}}
                          : $signed({{(A-1){1'b0}}, 1'b1}) <<< (desp - 4'd1);
  reg signed [A-1:0] suma;
  reg                v5, s5, d5;
  always @(posedge clk) begin
    suma <= f0 + f1 + f2 + rnd;
    v5 <= v4 & ~rst; s5 <= s4; d5 <= d4;
  end
  // etapa 6: desplazamiento aritmético, sesgo y saturación a [0, 2^BPP - 1]
  wire signed [A-1:0] q = (suma >>> desp) + $signed({{(A-BPP){1'b0}}, sesgo});
  always @(posedge clk) begin
    if (!d5 || q < 0)
      pix_s <= {BPP{1'b0}};
    else if (q > (1 << BPP) - 1)
      pix_s <= {BPP{1'b1}};
    else
      pix_s <= q[BPP-1:0];
    val_s <= v5 & ~rst;
    sof_s <= s5;
  end
endmodule
