// Red binaria 784-N1-10 para MNIST (56a), bit a bit igual que modelo.py.
// Bit 1 = +1, bit 0 = -1. Cada ciclo, P neuronas leen S bits de entrada y
// S bits de pesos: XNOR, popcount y suma al contador. Al final de la
// pasada, capa 1: h = (cuenta >= T); capa 2: z = cuenta. Luego el argmax.
// Pesos en rtl/w.hex y umbrales en rtl/t.hex (los escribe entrena.py).
module bnn #(
  parameter N0 = 784, N1 = 128, N2 = 10,  // entradas, ocultas, salidas
  parameter S  = 16,                      // bits por neurona y ciclo (>= 16)
  parameter P  = 8,                       // neuronas en paralelo
  parameter BT = 10                       // bits de contadores y umbrales
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          ent_val,           // palabra de 8 píxeles
  input  wire [63:0]   ent_dato,          // píxel 8m+k en el byte k
  output reg           listo,             // espera una imagen
  output reg           val_sal,           // un ciclo: clase lista
  output reg  [3:0]    clase,
  output reg  [BT-1:0] punt               // coincidencias de la clase
);
  localparam Q1 = (N1 + P - 1) / P, Q2 = (N2 + P - 1) / P;  // pasadas
  localparam C1 = N0 / S, C2 = N1 / S;    // trozos de S bits por capa
  localparam NW = N0 / 8, WS = S / 8;     // palabras: imagen y trozo
  localparam BS = $clog2(S) + 1;          // bits de un popcount de S
  localparam CARGA = 3'd0, CAPA1 = 3'd1, DRENA1 = 3'd2, CAPA2 = 3'd3,
             DRENA2 = 3'd4, ARGMAX = 3'd5, FIN = 3'd6;

  // ---- memorias: pesos y umbrales en BRAM, imagen binaria, capa oculta
  reg  [P*S-1:0]  w [0:Q1*C1+Q2*C2-1];
  reg  [P*BT-1:0] t [0:Q1-1];
  initial begin
    $readmemh("w.hex", w);  $readmemh("t.hex", t);
  end
  reg  [S-1:0]    img [0:C1-1];
  reg  [N1-1:0]   hid;
  reg  [BT-1:0]   z [0:Q2*P-1];

  // ---- etapa 0: control, direcciones y carga de la imagen
  reg  [2:0]  est;
  reg  [9:0]  dir;                        // dirección de w
  reg  [5:0]  c;                          // trozo dentro de la pasada
  reg  [4:0]  q;                          // pasada
  reg  [6:0]  nw;                         // palabras recibidas
  reg  [S-1:0] trozo;                     // trozo de imagen a medio llenar
  reg  [3:0]  k;                          // índice del argmax
  reg  [1:0]  espera;                     // ciclos de vaciado
  reg  [BT-1:0] mejor;
  wire [7:0]  bits = {ent_dato[63], ent_dato[55], ent_dato[47],
                      ent_dato[39], ent_dato[31], ent_dato[23],
                      ent_dato[15], ent_dato[7]};   // píxel >= 128
  wire [S-1:0] trozo_n = {bits, trozo[S-1:8]};
  wire        capa  = (est == CAPA2);
  wire [5:0]  cmax  = capa ? C2 - 1 : C1 - 1;
  wire [4:0]  qmax  = capa ? Q2 - 1 : Q1 - 1;

  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (rst) begin
      est <= CARGA;  listo <= 1'b1;  nw <= 0;
    end else case (est)
      CARGA: if (ent_val) begin
        trozo <= trozo_n;
        if (nw % WS == WS - 1) img[nw / WS] <= trozo_n;
        nw <= nw + 1;
        if (nw == NW - 1) begin
          est <= CAPA1;  listo <= 1'b0;  nw <= 0;
          dir <= 0;  c <= 0;  q <= 0;
        end
      end
      CAPA1, CAPA2: begin                 // un trozo por ciclo
        dir <= dir + 1;
        c   <= (c == cmax) ? 6'd0 : c + 1'b1;
        if (c == cmax) q <= q + 1'b1;
        if (c == cmax && q == qmax) begin
          est <= capa ? DRENA2 : DRENA1;  espera <= 0;  q <= 0;
        end
      end
      DRENA1, DRENA2: begin               // espera a que salga la cadena
        espera <= espera + 1'b1;
        if (espera == 2'd2) begin
          est <= (est == DRENA1) ? CAPA2 : ARGMAX;  k <= 0;
        end
      end
      ARGMAX: begin                       // el primer máximo
        if (k == 0 || z[k] > mejor) begin
          mejor <= z[k];  clase <= k;
        end
        k <= k + 1'b1;
        if (k == N2 - 1) est <= FIN;
      end
      default: begin                      // FIN
        val_sal <= 1'b1;  punt <= mejor;  listo <= 1'b1;  est <= CARGA;
      end
    endcase
  end

  // ---- etapa 1: lectura de pesos, umbrales y entradas (síncrona)
  reg  [P*S-1:0]  wq;
  reg  [P*BT-1:0] tq;
  reg  [S-1:0]    xi, xh;
  reg             v1, pri1, ult1, capa1;
  reg  [4:0]      q1;
  always @(posedge clk) begin
    wq <= w[dir];  tq <= t[q];  xi <= img[c];  xh <= hid[S*(c % C2) +: S];
    v1 <= (est == CAPA1) || (est == CAPA2);
    pri1 <= (c == 0);  ult1 <= (c == cmax);  capa1 <= capa;  q1 <= q;
  end

  // ---- etapa 2: XNOR y popcount en P carriles; acumula
  wire [S-1:0]    x = capa1 ? xh : xi;
  wire [P*BS-1:0] pc;
  reg  [P*BT-1:0] acc;
  reg  [P*BT-1:0] t2;
  reg             v2, capa2;
  reg  [4:0]      q2;
  genvar j;
  generate
    for (j = 0; j < P; j = j + 1) begin : carril
      popcount #(.N(S), .W(BS)) cuenta (
        .x(~(wq[S*j +: S] ^ x)), .c(pc[BS*j +: BS]));
    end
  endgenerate
  integer m, e;                           // un índice por bloque always
  always @(posedge clk) begin
    if (v1)
      for (m = 0; m < P; m = m + 1)
        acc[BT*m +: BT] <= (pri1 ? {BT{1'b0}} : acc[BT*m +: BT])
                           + pc[BS*m +: BS];
    v2 <= v1 && ult1;  capa2 <= capa1;  q2 <= q1;  t2 <= tq;
  end

  // ---- etapa 3: fin de pasada: umbral (capa 1) o puntuación (capa 2)
  always @(posedge clk)
    if (v2)
      for (e = 0; e < P; e = e + 1)
        if (!capa2) hid[P*q2 + e] <= (acc[BT*e +: BT] >= t2[BT*e +: BT]);
        else        z[P*q2 + e]   <= acc[BT*e +: BT];
endmodule
