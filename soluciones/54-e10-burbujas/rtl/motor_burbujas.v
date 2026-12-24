// Solución 53.10: el motor 54a con un contador de burbujas: ciclos de cálculo
// sin peso de la última inferencia, válido con val_sal.
// La red no está en el circuito: está en una tabla de descriptores (uno por
// capa) que el motor recorre. P MAC hacen todas las capas en secuencia.
// Los pesos llegan de una memoria externa por ráfagas a una FIFO de 2^AF
// palabras; un buscador recorre los descriptores por su cuenta y pide la
// ráfaga siguiente en cuanto hay sitio: precarga, también de la capa que
// viene. Las activaciones van y vuelven entre dos zonas de una BRAM.
module motor_burbujas #(
  parameter P  = 8,             // MAC por ciclo (potencia de 2)
  parameter LP = 3,             // log2(P)
  parameter WA = 32,            // acumulador y sesgos
  parameter AA = 8,             // dirección de activaciones (palabras de 8P)
  parameter AB = 6,             // dirección de sesgos (palabras de P sesgos)
  parameter AD = 3,             // log2 del número de descriptores
  parameter AF = 6,             // log2 de la profundidad de la FIFO de pesos
  parameter T  = 16,            // longitud máxima de una ráfaga (palabras)
  parameter AM = 20,            // dirección de la memoria de pesos
  parameter NZ = 16             // logits como máximo
) (
  input  wire                 clk,
  input  wire                 rst,
  // configuración: cfg_dir[11] = 0, palabra de descriptor; 1, sesgo
  input  wire                 cfg_we,
  input  wire          [11:0] cfg_dir,
  input  wire          [31:0] cfg_dato,
  // entrada: P bytes por palabra, la entrada P·m + k en el byte k
  input  wire                 ent_val,
  input  wire       [8*P-1:0] ent_dato,
  output wire                 listo,
  output reg                  val_sal,    // un ciclo: clase lista
  output reg            [3:0] clase,
  output reg  signed [WA-1:0] punt,       // logit de la clase
  output reg           [15:0] burbujas,   // con val_sal
  // memoria de pesos: petición de ráfaga (válido/listo) y datos en orden
  output reg                  mem_pide,
  output reg         [AM-1:0] mem_dir,
  output reg            [7:0] mem_lon,
  input  wire                 mem_acepta,
  input  wire                 mem_val,
  input  wire       [8*P-1:0] mem_dato
);
  localparam DESC = 3'd0, IMAGEN = 3'd1, CALC = 3'd2, DRENA = 3'd3,
             ARGMAX = 3'd4;
  localparam F_PARA = 2'd0, F_DESC = 2'd1, F_PIDE = 2'd2;

  // ---- tabla de descriptores: 4 palabras de 32 bits por capa
  //  0: dirección de los pesos   1: M (31:16), N (15:0)
  //  2: ult (31), S (28:24), sesgos (23:16), salida (15:8), entrada (7:0)
  //  3: palabras de pesos de la capa, ceil(M/P)·N (23:0; la calcula el
  //     compilador, así el hardware no necesita un multiplicador más)
  reg  [31:0] dmem [0:4*(1<<AD)-1];
  always @(posedge clk)
    if (cfg_we && !cfg_dir[11]) dmem[cfg_dir[AD+1:0]] <= cfg_dato;

  // ---- control: registros de la capa en curso
  reg  [2:0]    est;
  reg  [1:0]    c;                        // paso de la lectura de descriptor
  reg  [AD-1:0] d;                        // capa
  reg  [31:0]   dq;                       // palabra leída
  reg  [15:0]   N, M;
  reg  [AA-1:0] xb, yb;
  reg  [AB-1:0] bb;
  reg  [4:0]    S;
  reg           ult;
  reg  [15:0]   i;                        // entrada dentro de la pasada
  reg  [11:0]   q;                        // pasada
  reg  [AA-1:0] nw;                       // palabras de entrada recibidas
  reg  [4:0]    k;                        // índice del argmax
  reg           fin, uqf;                 // etapa 5: pasada terminada
  reg  [11:0]   qf;
  wire [11:0]   pas  = (M + P - 1) >> LP; // ceil(M/P)
  wire [15:0]   npal = (N + P - 1) >> LP; // palabras de la entrada
  wire          hay;                      // la FIFO tiene un peso
  wire          emite = (est == CALC) && hay;
  wire          espera = (est == CALC) && !hay;   // burbuja: falta un peso

  always @(posedge clk) dq <= dmem[{d, c}];

  always @(posedge clk) begin
    if (rst) begin
      est <= DESC;  d <= 0;  c <= 0;
    end else if (cfg_we && (est == IMAGEN || est == DESC)) begin
      est <= DESC;  d <= 0;  c <= 0;      // cambia la red: relee la capa 0
    end else case (est)
      DESC: begin                         // c = 1: llega la palabra 0
        c <= c + 1'b1;
        if (c == 2'd2) begin N <= dq[15:0];  M <= dq[31:16]; end
        if (c == 2'd3) begin
          xb <= dq[AA-1:0];  yb <= dq[8+AA-1:8];  bb <= dq[16+AB-1:16];
          S <= dq[28:24];  ult <= dq[31];
          i <= 0;  q <= 0;  nw <= 0;  c <= 0;
          est <= (d == 0) ? IMAGEN : CALC;
        end
      end
      IMAGEN: if (ent_val) begin
        nw <= nw + 1'b1;
        if (nw == npal - 1) est <= CALC;
      end
      CALC: if (hay) begin                // un término de P neuronas
        if (i == N - 1) begin
          i <= 0;
          if (q == pas - 1) est <= DRENA;
          else              q <= q + 1'b1;
        end else
          i <= i + 1'b1;
      end
      DRENA: if (fin && uqf) begin        // la última pasada está escrita
        if (ult) begin k <= 0;  est <= ARGMAX; end
        else     begin d <= d + 1'b1;  est <= DESC; end
      end
      default: begin                      // ARGMAX: un logit por ciclo
        k <= k + 1'b1;
        if (k == M - 1) begin d <= 0;  est <= DESC; end
      end
    endcase
  end
  assign listo = (est == IMAGEN);
  wire arranca = (est == IMAGEN) && ent_val && (nw == 0) && !rst;

  // ---- buscador de pesos: recorre los descriptores y pide ráfagas
  reg  [1:0]    fe;
  reg  [1:0]    fc;
  reg  [AD-1:0] fd;
  reg  [31:0]   fq;
  reg  [AM-1:0] fdir, resto;
  reg           fult;
  reg  [AF:0]   reservado;                // en la FIFO o pedidas sin llegar
  wire [AM-1:0] lon = (resto < T) ? resto : T;
  wire          acepta = mem_pide && mem_acepta;
  // lee las palabras 0, 3 y 2 del descriptor de la capa del buscador
  always @(posedge clk) fq <= dmem[{fd, (fc == 2'd1) ? 2'd3 : fc}];
  always @(posedge clk) begin
    if (rst) begin
      fe <= F_PARA;  mem_pide <= 1'b0;
    end else case (fe)
      F_PARA: if (arranca) begin fd <= 0;  fc <= 0;  fe <= F_DESC; end
      F_DESC: begin                       // fc = 1: llega la palabra 0
        fc <= fc + 1'b1;
        if (fc == 2'd1) fdir <= fq[AM-1:0];
        if (fc == 2'd2) resto <= fq[AM-1:0];   // palabras de pesos de la capa
        if (fc == 2'd3) begin
          fult <= fq[31];
          fc <= 0;  fe <= F_PIDE;
        end
      end
      default: begin                      // F_PIDE
        if (acepta) begin
          mem_pide <= 1'b0;
          fdir <= fdir + mem_lon;  resto <= resto - mem_lon;
        end else if (!mem_pide) begin
          if (resto == 0) begin
            if (fult) fe <= F_PARA;
            else begin fd <= fd + 1'b1;  fe <= F_DESC; end
          end else if (reservado + lon <= (1 << AF)) begin
            mem_pide <= 1'b1;  mem_dir <= fdir;  mem_lon <= lon[7:0];
          end
        end
      end
    endcase
  end
  always @(posedge clk)
    if (rst) reservado <= 0;
    else     reservado <= reservado + (acepta ? mem_lon : 8'd0) - emite;

  // ---- FIFO de pesos (BRAM): escribe la memoria, lee el control
  reg  [8*P-1:0] fifo [0:(1<<AF)-1];
  reg  [AF:0]    wp, rp;
  reg  [8*P-1:0] wd;
  assign hay = (wp != rp);
  always @(posedge clk) begin
    if (rst) wp <= 0;
    else if (mem_val) wp <= wp + 1'b1;
    if (mem_val) fifo[wp[AF-1:0]] <= mem_dato;
  end
  always @(posedge clk) begin
    if (rst) rp <= 0;
    else if (emite) rp <= rp + 1'b1;
    if (emite) wd <= fifo[rp[AF-1:0]];
  end

  // ---- activaciones (BRAM de dos zonas): entrada y salida de cada capa
  reg  [8*P-1:0] act [0:(1<<AA)-1];
  reg  [8*P-1:0] xd;
  wire [8*P-1:0] ysal;
  always @(posedge clk) begin
    if (est == IMAGEN && ent_val) act[xb + nw] <= ent_dato;
    else if (fin && !ult)        act[yb + qf[AA-1:0]] <= ysal;
    xd <= act[xb + i[AA+LP-1:LP]];
  end

  // ---- etapa 1: ficha que viaja con el dato
  reg        v1, pr1, ul1, uq1;
  reg [11:0] q1;
  reg [LP-1:0] sel1;
  always @(posedge clk) begin
    v1 <= emite && !rst;  pr1 <= (i == 0);  ul1 <= (i == N - 1);
    uq1 <= (q == pas - 1);  q1 <= q;  sel1 <= i[LP-1:0];
  end

  // ---- etapa 2: operandos registrados
  reg  [7:0]     xo;
  reg  [8*P-1:0] wo;
  reg        va, pra, ula, uqa;
  reg [11:0] qa;
  always @(posedge clk) begin
    xo <= xd[8*sel1 +: 8];  wo <= wd;
    va <= v1 && !rst;  pra <= pr1;  ula <= ul1;  uqa <= uq1;  qa <= q1;
  end

  // ---- etapa 3: P productos de 9 x 8 bits y lectura de los P sesgos
  reg  signed [16:0] prod [0:P-1];
  wire [WA*P-1:0]    bw;
  reg        v2, pr2, ul2, uq2;
  reg [11:0] q2;
  integer m;
  always @(posedge clk) begin
    for (m = 0; m < P; m = m + 1)
      prod[m] <= $signed({1'b0, xo}) * $signed(wo[8*m +: 8]);
    v2 <= va && !rst;  pr2 <= pra;  ul2 <= ula;  uq2 <= uqa;  q2 <= qa;
  end
  genvar g;
  generate for (g = 0; g < P; g = g + 1) begin : carril
    reg [WA-1:0] bm [0:(1<<AB)-1];      // sesgo de la neurona P·a + g
    reg [WA-1:0] bq;
    always @(posedge clk) begin
      if (cfg_we && cfg_dir[11] && cfg_dir[LP-1:0] == g)
        bm[cfg_dir[AB+LP-1:LP]] <= cfg_dato;
      bq <= bm[bb + qa[AB-1:0]];
    end
    assign bw[WA*g +: WA] = bq;
  end endgenerate

  // ---- etapa 4: P acumuladores; el primer término carga el sesgo
  reg  signed [WA-1:0] acc [0:P-1];
  always @(posedge clk) begin
    if (v2)
      for (m = 0; m < P; m = m + 1)
        acc[m] <= (pr2 ? $signed(bw[WA*m +: WA]) : acc[m]) + prod[m];
    fin <= v2 && ul2 && !rst;  uqf <= uq2;  qf <= q2;
  end

  // ---- etapa 5: ReLU, desplazamiento de S bits y saturación, o logits
  function [7:0] satura(input signed [WA-1:0] a, input [4:0] s);
    reg signed [WA-1:0] t;
    begin
      t = a >>> s;
      satura = (t < 0) ? 8'd0 : (t > 255) ? 8'd255 : t[7:0];
    end
  endfunction
  genvar h;
  generate for (h = 0; h < P; h = h + 1) begin : salida
    assign ysal[8*h +: 8] = satura(acc[h], S);
  end endgenerate
  reg  [WA-1:0] z [0:NZ-1];
  always @(posedge clk)
    if (fin && ult)
      for (m = 0; m < P; m = m + 1)
        if (qf * P + m < NZ) z[qf * P + m] <= acc[m];

  // ---- contador de burbujas: se borra al arrancar y se copia con val_sal
  reg  [15:0] cuenta;
  always @(posedge clk)
    if (rst || arranca) cuenta <= 0;
    else if (espera)    cuenta <= cuenta + 1'b1;

  // ---- argmax: gana el primer índice con el logit mayor
  reg  signed [WA-1:0] mejor;
  reg  [3:0]           cl;
  wire signed [WA-1:0] zk = z[k[3:0]];
  wire                 mayor = (k == 0) || (zk > mejor);
  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (est == ARGMAX && !rst) begin
      if (mayor) begin mejor <= zk;  cl <= k[3:0]; end
      if (k == M - 1) begin
        clase <= mayor ? k[3:0] : cl;  punt <= mayor ? zk : mejor;
        burbujas <= cuenta;  val_sal <= 1'b1;
      end
    end
  end
endmodule
