// Red que reconoce la modulación (59c): la red 28-32-16-7 del capítulo 48 en
// 8 bits, con P = 8 neuronas de 51a reutilizadas capa a capa. Cada pasada da
// P neuronas en N_in ciclos; los pesos se leen en orden (capa, pasada, entrada).
// Tablas: pesos.hex, sesgos.hex y requant.vh (las escribe entrena.py).
module red_mod (
  input  wire       clk,
  input  wire       rst,
  input  wire       ent_val,          // un rasgo cuantificado por ciclo
  input  wire [7:0] ent_x,
  output wire       listo,            // espera los 28 rasgos de un bloque
  output reg        val_sal,          // un ciclo: clase lista
  output reg  [2:0] clase,
  output reg  [7:0] punt              // logit de la clase, con su cero en 128
);
  `include "requant.vh"
  localparam P = 8;
  localparam CARGA = 2'd0, CAPA = 2'd1, ESPERA = 2'd2, ARGMAX = 2'd3;

  reg  [8*P-1:0] wrom [0:191];        // 4·28 + 2·32 + 1·16 palabras
  reg  [24:0]    brom [0:55];         // sesgos de 7 pasadas de P neuronas
  initial begin
    $readmemh("pesos.hex", wrom);
    $readmemh("sesgos.hex", brom);
  end
  reg  [7:0] a0 [0:27];               // rasgos
  reg  [7:0] a1 [0:31];               // capa 1
  reg  [7:0] a2 [0:15];               // capa 2
  reg  [7:0] a3 [0:7];                // logits

  // ---- control: emite un término de P neuronas por ciclo
  reg  [1:0] est, capa;
  reg  [5:0] i;
  reg  [1:0] q;
  reg  [2:0] g;                       // pasada global (fila de sesgos)
  reg  [7:0] dir;
  reg  [4:0] nw;
  reg  [2:0] k;
  wire [5:0] nin  = (capa == 2'd1) ? 6'd27 : (capa == 2'd2) ? 6'd31 : 6'd15;
  wire [1:0] qmax = (capa == 2'd1) ? 2'd3 : (capa == 2'd2) ? 2'd1 : 2'd0;
  wire       vs;                      // salida de las neuronas
  reg  [1:0] tk_capa, tk_q;           // a qué pasada pertenece
  wire       ultima = vs && (tk_q == ((tk_capa == 2'd1) ? 2'd3 :
                                      (tk_capa == 2'd2) ? 2'd1 : 2'd0));
  always @(posedge clk) begin
    if (rst) begin
      est <= CARGA;  nw <= 0;
    end else case (est)
      CARGA: if (ent_val) begin
        a0[nw] <= ent_x;
        nw <= nw + 1'b1;
        if (nw == 5'd27) begin
          nw <= 0;  capa <= 2'd1;  i <= 0;  q <= 0;  g <= 0;  dir <= 0;
          est <= CAPA;
        end
      end
      CAPA: begin
        dir <= dir + 1'b1;
        if (i == nin) begin
          i <= 0;  g <= g + 1'b1;
          if (q == qmax) begin q <= 0;  est <= ESPERA; end
          else             q <= q + 1'b1;
        end else
          i <= i + 1'b1;
      end
      ESPERA: if (ultima) begin       // la capa está escrita
        if (capa == 2'd3) begin k <= 0;  est <= ARGMAX; end
        else begin capa <= capa + 1'b1;  est <= CAPA; end
      end
      default: begin                  // ARGMAX: un logit por ciclo
        k <= k + 1'b1;
        if (k == 3'd6) est <= CARGA;
      end
    endcase
  end
  assign listo = (est == CARGA);

  // ---- etapa 1: pesos (BRAM), entrada y ficha del término
  reg  [8*P-1:0] wd;
  reg  [7:0]     x1;
  reg            v1, pr1, ul1;
  reg  [1:0]     capa1, q1;
  reg  [2:0]     g1;
  always @(posedge clk) begin
    wd    <= wrom[dir];
    x1    <= (capa == 2'd1) ? a0[i] : (capa == 2'd2) ? a1[i] : a2[i[3:0]];
    v1    <= (est == CAPA) && !rst;
    pr1   <= (i == 0);
    ul1   <= (i == nin);
    capa1 <= capa;  q1 <= q;  g1 <= g;
    if (v1 && ul1) begin tk_capa <= capa1;  tk_q <= q1; end
  end

  // ---- P neuronas de 51a; m0 y desp de la capa en curso
  wire [15:0] m0 = (capa == 2'd1) ? M0_1 : (capa == 2'd2) ? M0_2 : M0_3;
  wire [5:0]  ds = (capa == 2'd1) ? D_1  : (capa == 2'd2) ? D_2  : D_3;
  wire [8*P-1:0] y;
  wire [P-1:0]   vsal;
  genvar n;
  generate for (n = 0; n < P; n = n + 1) begin : neu
    neurona #(.BX(8), .BW(8), .NLOG(8), .BM(16)) u (
      .clk(clk), .rst(rst), .val(v1), .primero(pr1), .ultimo(ul1),
      .x(x1), .w(wd[8*n +: 8]), .sesgo(brom[{g1, 3'd0} + n]), .m0(m0), .desp(ds),
      .y(y[8*n +: 8]), .val_sal(vsal[n]));
  end endgenerate
  assign vs = vsal[0];

  // ---- escritura de la pasada en la memoria de la capa siguiente
  integer m;
  always @(posedge clk)
    if (vs)
      for (m = 0; m < P; m = m + 1)
        case (tk_capa)
          2'd1:    a1[{tk_q, 3'd0} + m] <= y[8*m +: 8];
          2'd2:    if (tk_q[0] == 1'b0) a2[m] <= y[8*m +: 8];
                   else                 a2[8 + m] <= y[8*m +: 8];
          default: a3[m] <= y[8*m +: 8];
        endcase

  // ---- argmax: gana el primer índice con el byte mayor
  reg  [7:0] mejor;
  reg  [2:0] cl;
  wire [7:0] ak = a3[k];
  wire       mayor = (k == 0) || (ak > mejor);
  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (est == ARGMAX && !rst) begin
      if (mayor) begin mejor <= ak;  cl <= k; end
      if (k == 3'd6) begin
        clase <= mayor ? k : cl;  punt <= mayor ? ak : mejor;  val_sal <= 1'b1;
      end
    end
  end
endmodule
