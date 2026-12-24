// Suma de ventana: y[n] = x[n] + x[n-1] + ... + x[n-N+1], con signo.
// ARQ elige la arquitectura de la suma: 0 cadena, 1 árbol, 2 árbol segmentado.
// Latencia de x a y: 2 ciclos (ARQ 0 y 1) o 2 + log2(N) ciclos (ARQ 2).
module suma_ventana #(
  parameter int W   = 12,   // bits de cada muestra
  parameter int N   = 8,    // muestras de la ventana (N >= 2)
  parameter int ARQ = 2     // 0 cadena, 1 árbol, 2 árbol segmentado
) (
  input  logic                          clk,
  input  logic                          rst,
  input  logic                          ent_val,  // hay muestra en x
  input  logic signed [W-1:0]           x,
  output logic                          sal_val,  // hay suma en y
  output logic signed [W+$clog2(N)-1:0] y
);
  localparam int L  = $clog2(N);   // niveles del árbol
  localparam int WS = W + L;       // bits de la suma: no desborda nunca
  localparam int H  = 1 << L;      // hojas del árbol: N redondeado a 2^L

  // Registro de desplazamiento: v[0] es la muestra más reciente
  logic signed [W-1:0] v [N];
  logic                val0;
  always_ff @(posedge clk) begin
    if (rst) begin
      for (int i = 0; i < N; i++) v[i] <= '0;
      val0 <= 1'b0;
    end else begin
      val0 <= ent_val;
      if (ent_val) begin
        v[0] <= x;
        for (int i = 1; i < N; i++) v[i] <= v[i-1];
      end
    end
  end

  logic signed [WS-1:0] suma;   // la suma de las N muestras de v
  logic                 val_s;  // su validez
  generate
    if (ARQ == 0) begin : cadena
      // N-1 sumadores en fila: p[i] = v[0] + ... + v[i]
      logic signed [WS-1:0] p [N];
      assign p[0] = v[0];
      for (genvar i = 1; i < N; i++) begin : eslabon
        assign p[i] = p[i-1] + v[i];
      end
      assign suma  = p[N-1];
      assign val_s = val0;
    end else begin : arbol
      // Árbol en un vector de 2H nodos: el nodo k suma sus hijos 2k y 2k+1;
      // las hojas son H..2H-1 y la raíz es t[1]. El nivel l suma con W + l bits.
      wire signed [WS-1:0] t [2*H];
      wire                 vn [L+1];      // validez a la salida de cada nivel
      for (genvar j = 0; j < H; j++) begin : hoja
        assign t[H+j] = (j < N) ? v[j % N] : '0;
      end
      assign vn[0] = val0;
      for (genvar l = 1; l <= L; l++) begin : nivel
        localparam int A = W + l;
        for (genvar k = H >> l; k < (H >> (l-1)); k++) begin : nodo
          // los hijos tienen A-1 bits útiles; el resto es extensión del signo
          wire signed [A-1:0] s = $signed(t[2*k][A-2:0])
                                + $signed(t[2*k+1][A-2:0]);
          if (ARQ == 2) begin : seg      // un registro detrás de cada sumador
            logic signed [A-1:0] r;
            always_ff @(posedge clk) r <= s;
            assign t[k] = r;
          end else begin : comb
            assign t[k] = s;
          end
        end
        if (ARQ == 2) begin : seg
          logic r;
          always_ff @(posedge clk) r <= rst ? 1'b0 : vn[l-1];
          assign vn[l] = r;
        end else begin : comb
          assign vn[l] = vn[l-1];
        end
      end
      assign suma  = t[1];
      assign val_s = vn[L];
    end
  endgenerate

  // Registro de salida
  always_ff @(posedge clk) begin
    if (rst) sal_val <= 1'b0;
    else     sal_val <= val_s;
    y <= suma;
  end
endmodule
