// Solución del ejercicio 23.9: la FFT de 28a con el producto complejo de tres multiplicadores.
// FFT radix-2 en flujo (SDF, diezmado en frecuencia), una muestra por ciclo.
// Entrada y salida en orden natural; ent_val es el habilitador de todo el cauce.
// Bit a bit igual que modelo.py; tablas de giros w8.hex … w4096.hex (modelo.py).

// Línea de retardo de D muestras: registros si D < 8; si no, RAM de D - 1 y un
// registro a su salida, que saca la lectura de la BRAM del lazo de la mariposa.
module fft_retardo #(parameter A = 32, parameter D = 4) (
  input  wire         clk, rst, ce,
  input  wire [A-1:0] din,
  output wire [A-1:0] dout
);
  generate if (D < 8) begin : desp
    reg [A-1:0] r [0:D-1];
    integer j;
    always @(posedge clk)
      if (ce) begin
        r[0] <= din;
        for (j = 1; j < D; j = j + 1) r[j] <= r[j-1];
      end
    assign dout = r[D-1];
  end else begin : ram
    localparam M = D - 1;
    reg  [A-1:0] mem [0:M-1];
    reg  [$clog2(M)-1:0] pe;              // puntero de escritura
    wire [$clog2(M)-1:0] pl = (pe == M - 1) ? 0 : pe + 1'b1;   // la siguiente
    reg  [A-1:0] ql, q2;
    always @(posedge clk) begin
      if (ce) begin
        mem[pe] <= din;
        ql <= mem[pl];                    // escrita hace M - 1 muestras
        q2 <= ql;                         // registro de salida
        pe <= pl;
      end
      if (rst) pe <= 0;
    end
    assign dout = q2;
  end endgenerate
endmodule

// Etapa ET: mariposa con retardo de D = N/2^(ET+1) y producto por W_M^k (M = 2D).
module fft_etapa #(
  parameter N = 256, parameter ET = 0, parameter W = 16, parameter ESC = 1
) (
  input  wire                   clk, rst, ce,
  input  wire [$clog2(N)-1:0]   c,        // índice de la muestra de entrada
  input  wire signed [W-1:0]    xr, xi,
  output reg  signed [W-1:0]    yr, yi    // 3 ciclos después, índice c - D
);
  localparam S = $clog2(N), D = N >> (ET + 1), M = 2 * D, T = 18;
  localparam signed [W+1:0] MAXV = (1 <<< (W - 1)) - 1, MINV = -(1 <<< (W - 1));

  function signed [W-1:0] sat(input signed [W+T+2:0] v);
    sat = (v > MAXV) ? MAXV : (v < MINV) ? MINV : v[W-1:0];
  endfunction
  function signed [W:0] mitad(input signed [W:0] v);   // v/2 al par
    mitad = (v >>> 1) + $signed({1'b0, v[0] & v[1]});
  endfunction

  wire seg = c[S-1-ET];                    // 1: segunda mitad del bloque de M
  wire [S-1:0] k = c & (D - 1);
  wire signed [W-1:0] dr, di;            // salida de la línea de retardo

  // mariposa: d es la muestra a, la entrada x es la b
  wire signed [W:0] sr = dr + xr, si = di + xi, fr = dr - xr, fi = di - xi;
  wire signed [W-1:0] bsr = sat(ESC ? mitad(sr) : sr), bsi = sat(ESC ? mitad(si) : si);
  wire signed [W-1:0] bfr = sat(ESC ? mitad(fr) : fr), bfi = sat(ESC ? mitad(fi) : fi);
  // seg = 1: sale la suma y la diferencia entra al retardo
  // seg = 0: sale la diferencia del bloque anterior y la entrada entra al retardo
  wire signed [W-1:0] ur = seg ? bsr : dr, ui = seg ? bsi : di;
  wire signed [W-1:0] lr = seg ? bfr : xr, li = seg ? bfi : xi;

  fft_retardo #(.A(2 * W), .D(D)) ret (.clk(clk), .rst(rst), .ce(ce),
    .din({lr, li}), .dout({dr, di}));

  reg signed [W-1:0] ur1, ui1;
  always @(posedge clk) if (ce) begin ur1 <= ur; ui1 <= ui; end

  generate if (M <= 4) begin : trivial      // W_2^0 = 1, W_4^1 = -j
    reg j1;
    reg signed [W-1:0] vr2, vi2;
    wire signed [W:0] nur = -$signed({ur1[W-1], ur1});   // -ur1 en W+1 bits
    always @(posedge clk) if (ce) begin
      j1  <= (M == 4) && !seg && k[0];
      vr2 <= j1 ? ui1 : ur1;
      vi2 <= j1 ? sat(nur) : ui1;
      yr  <= vr2;
      yi  <= vi2;
    end
  end else begin : producto
    reg [2*T-1:0] rom [0:D-1];               // {re, im} de W_M^k, escala 2^16
    if      (M == 8)    initial $readmemh("w8.hex", rom);
    else if (M == 16)   initial $readmemh("w16.hex", rom);
    else if (M == 32)   initial $readmemh("w32.hex", rom);
    else if (M == 64)   initial $readmemh("w64.hex", rom);
    else if (M == 128)  initial $readmemh("w128.hex", rom);
    else if (M == 256)  initial $readmemh("w256.hex", rom);
    else if (M == 512)  initial $readmemh("w512.hex", rom);
    else if (M == 1024) initial $readmemh("w1024.hex", rom);
    else if (M == 2048) initial $readmemh("w2048.hex", rom);
    else                initial $readmemh("w4096.hex", rom);
    reg [2*T-1:0] w1;
    reg signed [W+T:0] k1, k2, k3;          // tres productos: 3 DSP
    wire signed [T-1:0] wr1 = w1[2*T-1:T], wi1 = w1[T-1:0];
    wire signed [W:0]   su = ur1 + ui1;    // pre-sumas (el DSP48E2 las hace dentro)
    wire signed [T:0]   dw = wi1 - wr1, sw = wr1 + wi1;
    wire signed [W+T+1:0] pr = k1 - k3, pi = k1 + k2;
    always @(posedge clk) if (ce) begin
      w1 <= rom[seg ? 0 : k];                  // en la suma, W^0 = 1
      k1 <= wr1 * su;                        // wr·(ur + ui)
      k2 <= ur1 * dw;                        // ur·(wi − wr)
      k3 <= ui1 * sw;                        // ui·(wr + wi)
      yr <= sat((pr + (1 <<< (T - 3))) >>> (T - 2));   // wr·ur − wi·ui
      yi <= sat((pi + (1 <<< (T - 3))) >>> (T - 2));   // wr·ui + wi·ur
    end
  end endgenerate
endmodule

module fft #(
  parameter N       = 256,   // puntos: potencia de 2, de 8 a 4096
  parameter W       = 16,    // bits de cada componente, con signo
  parameter ESCALA  = -1,    // bit s = 1: la etapa s divide entre 2 (-1: todas)
  parameter INVERSA = 0      // 1: transformada inversa
) (
  input  wire                   clk, rst,
  input  wire                   ent_val,             // muestra válida: avanza el cauce
  input  wire signed [W-1:0]    ent_re, ent_im,
  output reg                    sal_val, sal_ini,    // sal_ini: bin 0 de una trama
  output reg  [$clog2(N)-1:0]   sal_k,               // índice del bin
  output reg  signed [W-1:0]    sal_re, sal_im
);
  localparam S = $clog2(N);
  localparam OFS = N + 3 * S;          // retardo de la última etapa
  localparam LAT = 2 * N + 3 * S + 1;  // de la muestra n a su bin n
  wire ce = ent_val;

  reg [S:0] cnt;                       // muestras válidas desde el reset, mód. 2N
  reg [$clog2(LAT+1)-1:0] llenado;
  wire signed [W-1:0] xr [0:S], xi [0:S];
  reg  signed [W-1:0] er, ei;
  always @(posedge clk) if (ce) begin
    er <= INVERSA ? ent_im : ent_re;   // la inversa intercambia re e im
    ei <= INVERSA ? ent_re : ent_im;
  end
  assign xr[0] = er;
  assign xi[0] = ei;

  genvar s, b;
  generate for (s = 0; s < S; s = s + 1) begin : et
    wire [S-1:0] c = cnt - (1 + 3 * s + N - (N >> s));
    fft_etapa #(.N(N), .ET(s), .W(W), .ESC(ESCALA < 0 ? 1 : (ESCALA >> s) & 1))
      u (.clk(clk), .rst(rst), .ce(ce), .c(c), .xr(xr[s]), .xi(xi[s]),
         .yr(xr[s+1]), .yi(xi[s+1]));
  end endgenerate

  // reordenación: una RAM de N; las tramas alternan dirección natural e invertida
  wire [S:0] p = cnt - OFS;
  wire [S-1:0] irev;
  generate for (b = 0; b < S; b = b + 1) begin : rv
    assign irev[b] = p[S-1-b];
  end endgenerate
  wire [S-1:0] dir = p[S] ? irev : p[S-1:0];
  reg [2*W-1:0] mem [0:N-1];
  reg [2*W-1:0] q, wd;
  reg [S-1:0] wa;
  always @(posedge clk) if (ce) begin
    q  <= mem[dir];                    // lee el dato de la trama anterior
    wa <= dir;
    wd <= {xr[S], xi[S]};
    mem[wa] <= wd;                     // y escribe en su sitio un ciclo después
  end

  always @(posedge clk) begin
    if (rst) begin
      cnt <= 0;
      llenado <= 0;
      sal_val <= 0;
      sal_ini <= 0;
    end else begin
      sal_val <= ce && llenado == LAT;
      sal_ini <= ce && llenado == LAT && cnt[S-1:0] == LAT % N;
      if (ce) begin
        cnt <= cnt + 1'b1;
        if (llenado != LAT) llenado <= llenado + 1'b1;
        sal_k  <= cnt - LAT;
        sal_re <= INVERSA ? q[W-1:0] : q[2*W-1:W];
        sal_im <= INVERSA ? q[2*W-1:W] : q[W-1:0];
      end
    end
  end
endmodule
