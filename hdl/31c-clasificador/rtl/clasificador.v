// Clasificador de sonidos (31c): cuatro rasgos por trama de 2^LN muestras
// y una red densa 4-8-4 con pesos de 8 bits, calculada con un solo MAC.
//   A = Σ|x|, D = Σ|x[n]-x[n-1]|, Z = cambios de signo, M = max|x|
//   f = [L(A), L(D)-L(A), Z/2, L(M)+8·LN-L(A)],  L = log2 de Mitchell
// Clases: 0 silencio, 1 tono, 2 ruido, 3 golpe. Pesos de entrena.py.
module clasificador #(
  parameter W  = 16,                    // bits de x
  parameter LN = 9                      // trama de 2^LN muestras
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,   // hay muestra
  input  wire signed [W-1:0] x,
  output reg                 val_sal,   // un ciclo: trama clasificada
  output reg         [1:0]   clase,
  output reg  signed [23:0]  punt,      // logit de la clase elegida
  output reg  signed [9:0]   f0, f1, f2, f3   // rasgos de la trama
);
  `include "red.vh"                     // localparam S1 (de entrena.py)
  localparam WA = W + LN + 1;           // bits de A y D
  reg signed [7:0]  w1 [0:31];          // pesos y sesgos: ROM pequeñas
  reg signed [23:0] b1 [0:7];
  reg signed [7:0]  w2 [0:31];
  reg signed [23:0] b2 [0:3];
  initial begin
    $readmemh("pesos1.hex", w1);  $readmemh("sesgos1.hex", b1);
    $readmemh("pesos2.hex", w2);  $readmemh("sesgos2.hex", b2);
  end

  // log2 de Mitchell en octavos: 8·(posición del 1 alto) + 3 bits más
  function [7:0] log2m(input [WA-1:0] v);
    integer b;
    reg [4:0]    k;
    reg [WA-1:0] nv;
    begin
      k = 0;
      for (b = 1; b < WA; b = b + 1)
        if (v[b]) k = b;
      nv = v << (WA - 1 - k);           // el 1 alto, arriba del todo
      log2m = {k, nv[WA-2 -: 3]};
    end
  endfunction

  // ---- rasgos en flujo: cuatro acumuladores y un contador de trama
  reg  signed [W-1:0]  xp;              // muestra anterior
  reg         [WA-1:0] sa, sd, A, D;
  reg         [LN:0]   sz, Z;
  reg         [W-1:0]  sm, M;
  reg         [LN-1:0] n;
  reg                  cierra;          // trama completa: calcula
  wire signed [W:0]    xe = x;
  wire        [W:0]    ax = xe[W] ? -xe : xe;          // |x|
  wire signed [W+1:0]  df = x - xp;
  wire        [W+1:0]  ad = df[W+1] ? -df : df;        // |x - xp|
  wire                 cz = x[W-1] ^ xp[W-1];          // cambio de signo
  wire        [W-1:0]  mx = (ax[W-1:0] > sm) ? ax[W-1:0] : sm;
  wire        [7:0]    la = log2m(A), ld = log2m(D), lm = log2m(M);

  always @(posedge clk) begin
    cierra <= 1'b0;
    if (rst) begin
      sa <= 0;  sd <= 0;  sz <= 0;  sm <= 0;  n <= 0;  xp <= 0;
    end else if (val_ent) begin
      xp <= x;
      n  <= n + 1'b1;
      if (&n) begin                     // última muestra de la trama
        A <= sa + ax;  D <= sd + ad;  Z <= sz + cz;  M <= mx;
        sa <= 0;  sd <= 0;  sz <= 0;  sm <= 0;  cierra <= 1'b1;
      end else begin
        sa <= sa + ax;  sd <= sd + ad;  sz <= sz + cz;  sm <= mx;
      end
    end
  end

  // ---- la red: un producto por ciclo; o = neurona, e = entrada
  localparam REPOSO = 2'd0, CAPA1 = 2'd1, CAPA2 = 2'd2, FIN = 2'd3;
  reg         [1:0]  est;
  reg         [2:0]  o, e;
  reg         [7:0]  h [0:7];           // capa oculta, sin signo
  reg  signed [23:0] acc, mejor;
  reg         [1:0]  cl;
  wire signed [9:0]  fe = (e == 0) ? f0 : (e == 1) ? f1 : (e == 2) ? f2 : f3;
  wire signed [9:0]  op = (est == CAPA1) ? fe : $signed({2'b00, h[e]});
  wire signed [7:0]  w  = (est == CAPA1) ? w1[{o, e[1:0]}] : w2[{o[1:0], e}];
  wire signed [23:0] b  = (est == CAPA1) ? b1[o] : b2[o[1:0]];
  wire signed [23:0] suma = ((e == 0) ? b : acc) + w * op;
  wire signed [23:0] desp = suma >>> S1;
  wire        [7:0]  hq = suma[23] ? 8'd0 : (desp > 255) ? 8'd255 : desp[7:0];

  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (rst) begin
      est <= REPOSO;
    end else case (est)
      REPOSO: if (cierra) begin         // los rasgos, de los registros
        f0 <= la;
        f1 <= $signed({2'b00, ld}) - $signed({2'b00, la});
        f2 <= Z >> 1;
        f3 <= $signed({2'b00, lm}) + 8 * LN - $signed({2'b00, la});
        o <= 0;  e <= 0;  est <= CAPA1;
      end
      CAPA1: begin                      // h[o] = ReLU(b1 + w1·f) >> S1
        acc <= suma;
        e   <= (e == 3) ? 3'd0 : e + 1'b1;
        if (e == 3) begin
          h[o] <= hq;
          o    <= (o == 7) ? 3'd0 : o + 1'b1;
          if (o == 7) est <= CAPA2;
        end
      end
      CAPA2: begin                      // logit[o] = b2 + w2·h; argmax
        acc <= suma;
        e   <= e + 1'b1;
        if (e == 7) begin
          if (o == 0 || suma > mejor) begin
            mejor <= suma;  cl <= o[1:0];
          end
          o <= o + 1'b1;
          if (o == 3) est <= FIN;
        end
      end
      FIN: begin
        clase <= cl;  punt <= mejor;  val_sal <= 1'b1;  est <= REPOSO;
      end
    endcase
  end
endmodule
