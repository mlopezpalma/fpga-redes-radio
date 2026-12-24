// Solución del ejercicio 47.10: 52a con contadores de ocupación (total y utiles).
// Array sistólico N×N, estacionario en salidas: C = A·B con enteros de W bits.
// En cada ciclo entra una columna de A (a_col: A[i][k] en los bits W·i) y una fila
// de B (b_fila: B[k][j] en los bits W·j). ent_pri marca k = 0 y ent_ult, k = K − 1.
// C[i][j] sale en c, bits ACC·(N·i + j), con sal_val, K + 2N ciclos tras k = 0.
// Productos seguidos sin hueco si el siguiente dura K ≥ 2N − 1 ciclos.
module sistolico_ocup #(parameter N = 4, W = 8, ACC = 24) (
  input  wire               clk, rst,
  input  wire               ent_val, ent_pri, ent_ult,
  input  wire [N*W-1:0]     a_col, b_fila,
  output wire               sal_val,
  output wire [N*N*ACC-1:0] c,
  output reg  [31:0]        total, utiles   // ciclos desde la 1.ª entrada; MAC del último PE
);
  wire [W-1:0] a_s [0:N-1];    // fila i de A tras el sesgo de i ciclos
  wire [2:0]   f_s [0:N-1];    // sus banderas {val, pri, ult}
  wire [W-1:0] b_s [0:N-1];    // columna j de B tras el sesgo de j ciclos
  wire [W-1:0] ah [0:N*N-1];   // a que cada PE pasa a su vecino de la derecha
  wire [2:0]   fh [0:N*N-1];
  wire [W-1:0] bv [0:N*N-1];   // b que cada PE pasa a su vecino de abajo
  wire         hecho [0:N*N-1];
  wire         util [0:N*N-1];  // el PE hace una MAC en este ciclo
  genvar i, j;
  generate
    // sesgo: la fila i y la columna i entran i ciclos tarde (registros en cadena)
    for (i = 0; i < N; i = i + 1) begin : sesgo
      if (i == 0) begin : directo
        assign a_s[0] = a_col[W-1:0];
        assign f_s[0] = {ent_val, ent_pri, ent_ult};
        assign b_s[0] = b_fila[W-1:0];
      end else begin : retardo
        reg [i*W-1:0] da = 0, db = 0;
        reg [3*i-1:0] df = 0;
        wire [(i+1)*W-1:0] na = {da, a_col[W*i +: W]};
        wire [(i+1)*W-1:0] nb = {db, b_fila[W*i +: W]};
        wire [3*i+2:0]     nf = {df, ent_val, ent_pri, ent_ult};
        always @(posedge clk) begin
          da <= na[i*W-1:0];
          db <= nb[i*W-1:0];
          df <= rst ? 0 : nf[3*i-1:0];
        end
        assign a_s[i] = da[i*W-1 -: W];
        assign b_s[i] = db[i*W-1 -: W];
        assign f_s[i] = df[3*i-1 -: 3];
      end
    end
    // la malla: el PE (i, j) recibe a de la izquierda y b de arriba
    for (i = 0; i < N; i = i + 1) begin : fila
      for (j = 0; j < N; j = j + 1) begin : col
        wire [W-1:0] a_izq = (j == 0) ? a_s[i] : ah[N*i + j - (j > 0)];
        wire [2:0]   f_izq = (j == 0) ? f_s[i] : fh[N*i + j - (j > 0)];
        wire [W-1:0] b_arr = (i == 0) ? b_s[j] : bv[N*(i - (i > 0)) + j];
        reg  [W-1:0] a_r = 0, b_r = 0;           // registros de entrada
        reg  [2:0]   f_r = 0, f_p = 0;           // banderas junto a a y a p
        reg  signed [2*W-1:0] p = 0;             // producto: el DSP
        reg  signed [ACC-1:0] acum = 0, res = 0;  // acumulador, resultado
        reg          h = 0;
        wire signed [ACC-1:0] base = f_p[1] ? {ACC{1'b0}} : acum;
        wire signed [ACC-1:0] suma = base + p;   // p se extiende con su signo
        always @(posedge clk) begin
          a_r <= a_izq;
          b_r <= b_arr;
          p   <= $signed(a_r) * $signed(b_r);
          if (f_p[2]) acum <= suma;               // k = 0 carga, el resto suma
          if (f_p[2] & f_p[0]) res <= suma;      // k = K − 1: copia el resultado
          if (rst) begin
            f_r <= 0; f_p <= 0; h <= 0;
          end else begin
            f_r <= f_izq; f_p <= f_r; h <= f_p[2] & f_p[0];
          end
        end
        assign ah[N*i + j] = a_r;
        assign fh[N*i + j] = f_r;
        assign bv[N*i + j] = b_r;
        assign hecho[N*i + j] = h;
        assign util[N*i + j] = f_p[2];
        assign c[ACC*(N*i + j) +: ACC] = res;
      end
    end
  endgenerate
  assign sal_val = hecho[N*N - 1];   // el último PE en terminar marca la salida
  // contadores: total empieza con la primera entrada; utiles cuenta las MAC
  reg en_marcha = 0;
  always @(posedge clk) begin
    if (rst) begin
      en_marcha <= 0; total <= 0; utiles <= 0;
    end else begin
      en_marcha <= en_marcha | ent_val;
      if (en_marcha | ent_val) total <= total + 1;
      if (util[N*N - 1]) utiles <= utiles + 1;
    end
  end
endmodule
