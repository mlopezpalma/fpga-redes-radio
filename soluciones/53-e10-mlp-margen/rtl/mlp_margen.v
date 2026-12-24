// Solución 48.10: la red de 53a con la segunda clase y el margen entre logits.
// Red densa 784-32-10 para MNIST, bit a bit igual que modelo.py.
// P MAC en paralelo: cada pasada calcula P neuronas leyendo una palabra de
// P pesos de 8 bits por ciclo. Capa 1: ceil(N1/P) pasadas de N0 ciclos;
// capa 2: ceil(N2/P) pasadas de N1 ciclos; luego el argmax en N2 ciclos.
// Pesos y sesgos en rtl/*.hex y S1 en rtl/red.vh (los escribe entrena.py).
module mlp_margen #(
  parameter N0 = 784, N1 = 32, N2 = 10,   // entradas, ocultas, salidas
  parameter P  = 8,                       // MAC por ciclo
  parameter WA = 32                       // bits del acumulador y sesgos
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 ent_val,    // palabra de 8 píxeles
  input  wire          [63:0] ent_dato,   // píxel 8m+k en el byte k
  output wire                 listo,      // espera una imagen
  output reg                  val_sal,    // un ciclo: clase lista
  output reg           [3:0]  clase,
  output reg  signed [WA-1:0] punt,       // logit de la clase
  output reg           [3:0]  clase2,     // segunda clase
  output reg         [WA-1:0] margen      // punt menos el segundo logit
);
  `include "red.vh"                       // localparam S1
  localparam PAS1 = (N1 + P - 1) / P, PAS2 = (N2 + P - 1) / P;
  localparam NPAL = N0 / 8;               // palabras por imagen
  localparam CARGA = 3'd0, CAPA1 = 3'd1, DRENA1 = 3'd2,
             CAPA2 = 3'd3, DRENA2 = 3'd4, ARGMAX = 3'd5;

  // ---- memorias: pesos en BRAM (lectura síncrona) e imagen
  reg  [8*P-1:0] w1 [0:PAS1*N0-1];
  reg  [8*P-1:0] w2 [0:PAS2*N1-1];
  reg  [WA-1:0]  b1 [0:PAS1*P-1];
  reg  [WA-1:0]  b2 [0:PAS2*P-1];
  reg  [63:0]    img [0:NPAL-1];
  initial begin
    $readmemh("w1.hex", w1);  $readmemh("w2.hex", w2);
    $readmemh("b1.hex", b1);  $readmemh("b2.hex", b2);
  end
  reg  [7:0]     h [0:PAS1*P-1];          // capa oculta (registros)
  reg  [WA-1:0]  z [0:PAS2*P-1];          // logits

  // ---- etapa 0: control y direcciones
  reg  [2:0]  est;
  reg  [9:0]  i;                          // entrada dentro de la pasada
  reg  [3:0]  q;                          // pasada
  reg  [13:0] dir;                        // dirección de w1 o w2
  reg  [6:0]  nw;                         // palabras recibidas
  reg  [3:0]  k;                          // índice del argmax
  reg         fin, caf, uqf;             // etapa 5: pasada terminada
  reg  [3:0]  qf;
  wire        emite = (est == CAPA1) || (est == CAPA2);
  wire        capa  = (est == CAPA2);     // 0: capa 1, 1: capa 2
  wire [9:0]  nmax  = capa ? N1 - 1 : N0 - 1;
  wire [3:0]  qmax  = capa ? PAS2 - 1 : PAS1 - 1;

  always @(posedge clk) begin
    if (rst) begin
      est <= CARGA;  nw <= 0;
    end else case (est)
      CARGA: if (ent_val) begin
        nw <= nw + 1'b1;
        if (nw == NPAL - 1) begin
          nw <= 0;  i <= 0;  q <= 0;  dir <= 0;  est <= CAPA1;
        end
      end
      CAPA1, CAPA2: begin                 // un término de P neuronas por ciclo
        dir <= dir + 1'b1;
        if (i == nmax) begin
          i <= 0;
          if (q == qmax) est <= capa ? DRENA2 : DRENA1;
          else           q <= q + 1'b1;
        end else
          i <= i + 1'b1;
      end
      DRENA1: if (fin && uqf) begin      // h completa: empieza la capa 2
        i <= 0;  q <= 0;  dir <= 0;  est <= CAPA2;
      end
      DRENA2: if (fin && uqf) begin
        k <= 0;  est <= ARGMAX;
      end
      default: begin                      // ARGMAX: un logit por ciclo
        k <= k + 1'b1;
        if (k == N2 - 1) est <= CARGA;
      end
    endcase
  end
  assign listo = (est == CARGA);

  // ---- etapa 1: lectura de las memorias (registrada: BRAM)
  reg  [8*P-1:0] w1d, w2d;
  reg  [63:0]    imgd;
  reg  [7:0]     hd;
  always @(posedge clk) begin
    if (est == CARGA && ent_val) img[nw] <= ent_dato;
    imgd <= img[i[9:3]];
  end
  always @(posedge clk) w1d <= w1[dir];
  always @(posedge clk) w2d <= w2[dir];
  always @(posedge clk) hd  <= h[i];
  // ficha que viaja con el dato: validez, primer y último término, capa,
  // última pasada, pasada y byte del píxel dentro de imgd
  reg        v1, pr1, ul1, ca1, uq1;
  reg  [3:0] q1;
  reg  [2:0] sel1;
  always @(posedge clk) begin
    v1  <= emite && !rst;  pr1 <= (i == 0);  ul1 <= (i == nmax);
    ca1 <= capa;  uq1 <= (q == qmax);  q1 <= q;  sel1 <= i[2:0];
  end

  // ---- etapa 2: operandos registrados (corta el camino BRAM-multiplicador)
  reg  [7:0]     xo;
  reg  [8*P-1:0] wo;
  reg        va, pra, ula, caa, uqa;
  reg  [3:0] qa;
  always @(posedge clk) begin
    xo <= ca1 ? hd : imgd[8*sel1 +: 8];
    wo <= ca1 ? w2d : w1d;
    va <= v1 && !rst;  pra <= pr1;  ula <= ul1;  caa <= ca1;  uqa <= uq1;
    qa <= q1;
  end

  // ---- etapa 3: P productos de 9 x 8 bits con signo (P DSP)
  reg  signed [16:0] prod [0:P-1];
  reg        v2, pr2, ul2, ca2, uq2;
  reg  [3:0] q2;
  integer m;
  always @(posedge clk) begin
    for (m = 0; m < P; m = m + 1)
      prod[m] <= $signed({1'b0, xo}) * $signed(wo[8*m +: 8]);
    v2 <= va && !rst;  pr2 <= pra;  ul2 <= ula;  ca2 <= caa;  uq2 <= uqa;
    q2 <= qa;
  end

  // ---- etapa 4: P acumuladores; el primer término carga el sesgo
  reg  signed [WA-1:0] acc [0:P-1];
  always @(posedge clk) begin
    if (v2)
      for (m = 0; m < P; m = m + 1)
        acc[m] <= (pr2 ? $signed(ca2 ? b2[q2*P + m] : b1[q2*P + m]) : acc[m])
                  + prod[m];
    fin <= v2 && ul2 && !rst;  caf <= ca2;  uqf <= uq2;  qf <= q2;
  end

  // ---- etapa 5: ReLU, desplazamiento y saturación (capa 1) o logits
  function [7:0] satura(input signed [WA-1:0] a);
    reg signed [WA-1:0] s;
    begin
      s = a >>> S1;
      satura = (s < 0) ? 8'd0 : (s > 255) ? 8'd255 : s[7:0];
    end
  endfunction
  always @(posedge clk)
    if (fin)
      for (m = 0; m < P; m = m + 1)
        if (caf) z[qf*P + m] <= acc[m];
        else     h[qf*P + m] <= satura(acc[m]);

  // ---- argmax con la segunda clase: en un empate gana el índice menor
  reg  signed [WA-1:0] mejor, seg;
  reg  [3:0]           cl, cl2;
  wire signed [WA-1:0] zk = z[k];
  wire                 mayor = (k == 0) || (zk > mejor);
  wire                 segun = !mayor && ((k == 1) || (zk > seg));
  // los valores tras este ciclo, para la salida del último logit
  wire signed [WA-1:0] m_n  = mayor ? zk : mejor;
  wire signed [WA-1:0] s_n  = mayor ? mejor : segun ? zk : seg;
  wire        [3:0]    c2_n = mayor ? cl : segun ? k : cl2;
  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (est == ARGMAX && !rst) begin
      mejor <= m_n;  seg <= s_n;  cl2 <= c2_n;
      if (mayor) cl <= k;
      if (k == N2 - 1) begin
        clase  <= mayor ? k : cl;  punt <= m_n;  clase2 <= c2_n;
        margen <= m_n - s_n;  val_sal <= 1'b1;
      end
    end
  end
endmodule
