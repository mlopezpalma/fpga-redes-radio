// Ecualización de histograma y tabla (LUT) programable, en flujo.
// Cada píxel sale por la tabla activa, pix_s = T[pix_e] (latencia 2), y a la
// vez se cuenta en el histograma (BRAM de 256 casillas). Tras el píxel
// ANCHO*ALTO de la imagen (contados desde sof_e), listo_e baja y el núcleo
// recorre las 256 casillas: acumula la CDF C(k), borra la casilla y, en
// modo 0, escribe en la otra tabla T(k) = mín(255, (C(k)·K + 2^(S-1)) >> S),
// con K = round(255·2^S / N); al acabar cambia de tabla y da fin un ciclo.
// La tabla nueva vale desde el primer píxel de la imagen siguiente.
// En modo 1 la tabla no cambia: tabla_we escribe tabla_dato en la casilla
// tabla_dir de la tabla activa (una curva gamma, por ejemplo).
// Tras el reset, el mismo recorrido borra el histograma y carga T(k) = k.
module ecualizacion #(
  parameter ANCHO = 160,
  parameter ALTO = 120,
  parameter S = 24
) (
  input  wire       clk,
  input  wire       rst,
  input  wire       val_e,       // solo con listo_e = 1
  input  wire       sof_e,
  input  wire [7:0] pix_e,
  output reg        listo_e,     // 0 mientras recorre el histograma
  input  wire       modo,        // 0 ecualiza; 1 tabla cargada
  input  wire       tabla_we,
  input  wire [7:0] tabla_dir,
  input  wire [7:0] tabla_dato,
  output reg        val_s,
  output reg        sof_s,
  output reg  [7:0] pix_s,
  output reg        fin          // un ciclo: tabla nueva lista
);
  localparam integer N  = ANCHO * ALTO;
  localparam integer CW = $clog2(N + 1);
  localparam [63:0]  K  = ((64'd255 << S) + N / 2) / N;
  localparam integer KW = $clog2(K + 1);
  (* no_rw_check *)
  reg [CW-1:0] hist  [0:255];
  reg [7:0]    tabla [0:511];      // dos tablas: {banco, nivel}
  reg          act;                // tabla activa
  // ---- camino de los píxeles
  reg [CW-1:0] cnt;                // píxeles de la imagen ya vistos
  wire [CW-1:0] c_act = sof_e ? {CW{1'b0}} : cnt;
  reg [CW-1:0] hq;                 // casilla leída
  reg [7:0]    tq, a1;
  reg          v1, s1;
  reg [7:0]    aw;                 // última suma escrita: casilla,
  reg [CW-1:0] nw;                 // valor
  reg          vw;                 // y si fue en el ciclo anterior
  wire [CW-1:0] viejo = (vw && aw == a1) ? nw : hq;
  // ---- recorrido de las casillas
  reg          barre, inicio, modo_b, arranca;
  reg [8:0]    i;                  // casilla que se lee (256: no quedan)
  reg [7:0]    bi1, bi2, bi3;
  reg          bv1, bv2, bv3;
  reg [CW-1:0] cdf;
  reg [CW+KW-1:0] prod;
  wire [CW+KW-1:0] t_red = (prod + ({{(CW+KW-1){1'b0}}, 1'b1} << (S - 1))) >> S;
  wire [7:0]   t_nuevo = (t_red > 255) ? 8'd255 : t_red[7:0];
  // puertos de las memorias
  wire [7:0]   h_rd = barre ? i[7:0] : pix_e;
  wire         t_we_b = bv3 & (inicio | ~modo_b);
  wire [8:0]   t_wa = t_we_b ? {inicio ? 1'b0 : ~act, bi3} : {act, tabla_dir};
  wire [7:0]   t_wd = t_we_b ? (inicio ? bi3 : t_nuevo) : tabla_dato;
  wire         t_we = t_we_b | (tabla_we & modo & ~inicio);
  always @(posedge clk) begin
    if (val_e | barre)
      hq <= hist[h_rd];
    if (val_e)
      tq <= tabla[{act, pix_e}];
    if (v1)
      hist[a1] <= viejo + 1'b1;
    else if (bv1)
      hist[bi1] <= {CW{1'b0}};
    if (t_we)
      tabla[t_wa] <= t_wd;
  end
  always @(posedge clk) begin
    // etapa 1 de los píxeles
    v1 <= val_e;
    s1 <= sof_e;
    a1 <= pix_e;
    if (val_e)
      cnt <= c_act + 1'b1;
    // etapa 2: suma de la casilla y salida
    aw <= a1;
    nw <= viejo + 1'b1;
    vw <= v1;
    val_s <= v1;
    sof_s <= s1;
    if (v1)
      pix_s <= tq;
    // recorrido: lectura (i), CDF (1), producto (2) y tabla (3)
    fin <= 1'b0;
    arranca <= val_e && c_act == N - 1;
    if (val_e && c_act == N - 1)
      listo_e <= 1'b0;
    if (arranca) begin            // la última suma ya está escrita
      barre <= 1'b1; i <= 9'd0; modo_b <= modo; cdf <= {CW{1'b0}};
    end
    bv1 <= barre; bi1 <= i[7:0];
    if (barre) begin
      i <= i + 1'b1;
      if (i == 9'd255) barre <= 1'b0;
    end
    bv2 <= bv1; bi2 <= bi1;
    if (bv1) cdf <= cdf + hq;
    bv3 <= bv2; bi3 <= bi2;
    prod <= cdf * K[KW-1:0];
    if (bv3 && bi3 == 8'd255) begin
      if (!inicio && !modo_b) act <= ~act;
      fin <= ~inicio;
      inicio <= 1'b0;
      listo_e <= 1'b1;
      cnt <= {CW{1'b0}};
    end
    if (rst) begin
      barre <= 1'b1; inicio <= 1'b1; i <= 9'd0; act <= 1'b0; listo_e <= 1'b0;
      cnt <= {CW{1'b0}}; cdf <= {CW{1'b0}}; arranca <= 1'b0; modo_b <= 1'b0;
      v1 <= 1'b0; vw <= 1'b0; val_s <= 1'b0; fin <= 1'b0;
      bv1 <= 1'b0; bv2 <= 1'b0; bv3 <= 1'b0;
    end
  end
endmodule
