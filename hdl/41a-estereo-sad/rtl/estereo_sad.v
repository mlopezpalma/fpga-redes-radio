// 41a-estereo-sad: disparidad estéreo por SAD 3x3 en flujo, un píxel por ciclo.
// Entran a la vez el píxel izquierdo y el derecho de la misma posición.
// Para cada d = 0..D-1 suma |L - R(x-d)| en la ventana 3x3 y elige el
// menor (el menor d si empatan). Latencia: 6 + log2(D) ciclos.
// dentro_s = 1 si la ventana cae entera: fila >= 2 y columna >= D + 1.
module estereo_sad #(
  parameter ANCHO = 160,           // píxeles por línea
  parameter BPP   = 8,             // bits por píxel
  parameter D     = 16,            // disparidades: potencia de 2
  parameter DW    = $clog2(D),
  parameter S     = BPP + 4        // bits de la SAD: 9 (2^BPP - 1) < 2^S
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          val_e,
  input  wire          sof_e,
  input  wire [BPP-1:0] izq_e,
  input  wire [BPP-1:0] der_e,
  output reg           val_s,
  output reg           sof_s,
  output reg           dentro_s,
  output reg  [DW-1:0] disp_s,
  output reg  [S-1:0]  sad_s
);
  localparam C = BPP + 2;          // suma de una columna: 3 (2^BPP - 1) < 2^C
  localparam E = S + DW;           // nodo del árbol: {sad, d}
  localparam P = 2 * BPP;          // píxel doble de la ventana: {der, izq}
  // la ventana de 33a con píxeles dobles: una memoria y una cuenta
  wire         vv, sv, dv;
  wire [9*P-1:0] w;
  ventana3x3 #(.ANCHO(ANCHO), .BPP(P)) u_ventana (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e),
    .pix_e({der_e, izq_e}), .val_s(vv), .sof_s(sv), .dentro(dv),
    .ventana(w));
  // columna más nueva (c = 2) de cada imagen: filas y-2, y-1, y
  wire [3*BPP-1:0] l_col = {w[8*P +: BPP], w[5*P +: BPP], w[2*P +: BPP]};
  wire [3*BPP-1:0] r_col = {w[8*P+BPP +: BPP], w[5*P+BPP +: BPP],
                            w[2*P+BPP +: BPP]};
  integer i, r;

  // etapa 1: historia de columnas derechas y diferencias absolutas
  reg [3*BPP*D-1:0] hist;          // columna derecha en x-d, d = 0..D-1
  wire [3*BPP*D-1:0] r_d = {hist[3*BPP*(D-1)-1:0], r_col};
  reg [3*BPP*D-1:0] ad;            // |L - R| por disparidad y fila
  reg [BPP-1:0]     a, b;
  reg [DW-1:0]      run;           // columnas seguidas con ventana dentro
  reg               v1, s1, k1;
  always @(posedge clk) begin
    if (vv) begin
      hist <= r_d;                 // desplaza una columna
      for (i = 0; i < D; i = i + 1)
        for (r = 0; r < 3; r = r + 1) begin
          a = l_col[r*BPP +: BPP];
          b = r_d[(3*i+r)*BPP +: BPP];
          ad[(3*i+r)*BPP +: BPP] <= (a > b) ? a - b : b - a;
        end
      k1  <= dv && (run == D - 1);
      run <= !dv ? 0 : (run == D - 1) ? run : run + 1'b1;
      s1  <= sv;
    end
    v1 <= vv & ~rst;
    if (rst) run <= 0;
  end

  // etapa 2: suma de cada columna (tres filas)
  reg [C*D-1:0] c;
  reg           v2, s2, k2;
  always @(posedge clk) begin
    if (v1)
      for (i = 0; i < D; i = i + 1)
        c[i*C +: C] <= ad[3*i*BPP +: BPP] + ad[(3*i+1)*BPP +: BPP]
                     + ad[(3*i+2)*BPP +: BPP];
    if (v1) begin
      s2 <= s1; k2 <= k1;
    end
    v2 <= v1 & ~rst;
  end

  // etapa 3: SAD = columnas x, x-1 y x-2; son las hojas del árbol
  reg [C*D-1:0]     c1, c2;        // sumas de las columnas x-1 y x-2
  reg [E*2*D-1:0]   t;             // nodo j en [j*E +: E]; hojas D..2D-1
  reg [S-1:0]       suma;
  reg [DW-1:0]      idx;
  reg               v3, s3, k3;
  always @(posedge clk) begin
    if (v2) begin
      for (i = 0; i < D; i = i + 1) begin
        suma = c[i*C +: C] + c1[i*C +: C] + c2[i*C +: C];
        idx  = i;
        t[(D+i)*E +: E] <= {suma, idx};
      end
      c1 <= c;
      c2 <= c1;
      s3 <= s2; k3 <= k2;
    end
    v3 <= v2 & ~rst;
  end

  // etapas 4..3+log2(D): árbol del mínimo, un nivel por ciclo
  // el nodo j es el menor de 2j y 2j+1; en empate gana 2j (menor d)
  always @(posedge clk)
    for (i = 1; i < D; i = i + 1)
      t[i*E +: E] <= (t[(2*i+1)*E+DW +: S] < t[2*i*E+DW +: S])
                     ? t[(2*i+1)*E +: E] : t[2*i*E +: E];
  reg [DW-1:0] fv, fs, fk;         // banderas que acompañan al árbol
  always @(posedge clk) begin
    fv <= {fv[DW-2:0], v3 & ~rst};
    fs <= {fs[DW-2:0], s3};
    fk <= {fk[DW-2:0], k3};
    if (rst) fv <= 0;
  end

  // salida: la raíz (nodo 1), a cero fuera de la imagen
  always @(posedge clk) begin
    val_s    <= fv[DW-1] & ~rst;
    sof_s    <= fs[DW-1];
    dentro_s <= fk[DW-1];
    disp_s   <= fk[DW-1] ? t[E +: DW] : {DW{1'b0}};
    sad_s    <= fk[DW-1] ? t[E+DW +: S] : {S{1'b0}};
  end
endmodule
