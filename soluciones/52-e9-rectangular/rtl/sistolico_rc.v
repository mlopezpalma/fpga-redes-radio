// Solución del ejercicio 47.9: array sistólico R×C estacionario en salidas.
// A es R × K y B es K × C. C[i][j] sale en c, bits ACC·(C·i + j), con sal_val,
// K + (R − 1) + (C − 1) + 2 ciclos tras k = 0. Encadenado: K ≥ R + C − 1.
module sistolico_rc #(parameter R = 2, C = 6, W = 8, ACC = 24) (
  input  wire               clk, rst,
  input  wire               ent_val, ent_pri, ent_ult,
  input  wire [R*W-1:0]     a_col,
  input  wire [C*W-1:0]     b_fila,
  output wire               sal_val,
  output wire [R*C*ACC-1:0] c
);
  wire [W-1:0] a_s [0:R-1];    // fila i de A tras el sesgo de i ciclos
  wire [2:0]   f_s [0:R-1];    // sus banderas {val, pri, ult}
  wire [W-1:0] b_s [0:C-1];    // columna j de B tras el sesgo de j ciclos
  wire [W-1:0] ah [0:R*C-1];
  wire [2:0]   fh [0:R*C-1];
  wire [W-1:0] bv [0:R*C-1];
  wire         hecho [0:R*C-1];
  genvar i, j;
  generate
    // sesgo de las filas: la fila i entra i ciclos tarde, con sus banderas
    for (i = 0; i < R; i = i + 1) begin : sesgo_a
      if (i == 0) begin : directo
        assign a_s[0] = a_col[W-1:0];
        assign f_s[0] = {ent_val, ent_pri, ent_ult};
      end else begin : retardo
        reg [i*W-1:0] da = 0;
        reg [3*i-1:0] df = 0;
        wire [(i+1)*W-1:0] na = {da, a_col[W*i +: W]};
        wire [3*i+2:0]     nf = {df, ent_val, ent_pri, ent_ult};
        always @(posedge clk) begin
          da <= na[i*W-1:0];
          df <= rst ? 0 : nf[3*i-1:0];
        end
        assign a_s[i] = da[i*W-1 -: W];
        assign f_s[i] = df[3*i-1 -: 3];
      end
    end
    // sesgo de las columnas: la columna j entra j ciclos tarde
    for (j = 0; j < C; j = j + 1) begin : sesgo_b
      if (j == 0) begin : directo
        assign b_s[0] = b_fila[W-1:0];
      end else begin : retardo
        reg [j*W-1:0] db = 0;
        wire [(j+1)*W-1:0] nb = {db, b_fila[W*j +: W]};
        always @(posedge clk) db <= nb[j*W-1:0];
        assign b_s[j] = db[j*W-1 -: W];
      end
    end
    // la malla: el PE (i, j) recibe a de la izquierda y b de arriba
    for (i = 0; i < R; i = i + 1) begin : fila
      for (j = 0; j < C; j = j + 1) begin : col
        wire [W-1:0] a_izq = (j == 0) ? a_s[i] : ah[C*i + j - (j > 0)];
        wire [2:0]   f_izq = (j == 0) ? f_s[i] : fh[C*i + j - (j > 0)];
        wire [W-1:0] b_arr = (i == 0) ? b_s[j] : bv[C*(i - (i > 0)) + j];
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
        assign ah[C*i + j] = a_r;
        assign fh[C*i + j] = f_r;
        assign bv[C*i + j] = b_r;
        assign hecho[C*i + j] = h;
        assign c[ACC*(C*i + j) +: ACC] = res;
      end
    end
  endgenerate
  assign sal_val = hecho[R*C - 1];   // el último PE en terminar marca la salida
endmodule
