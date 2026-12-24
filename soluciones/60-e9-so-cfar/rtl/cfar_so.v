// Solución 54.9: CFAR del menor de los dos lados (SO-CFAR). Es 60a con Z = 2·min(Zi, Zd):
// las etapas 2 y 3 suman cada lado por separado y se quedan con el menor.
module cfar_so #(
  parameter N = 128, WP = 35,             // bins y bits de la potencia
  parameter H = 4, G = 2,                 // referencias y guardas a cada lado
  parameter FT = 8, WT = 12, TQ = 87,     // umbral t = TQ / 2^FT
  parameter KMIN = 1, KMAX = 63,          // bins que se deciden
  parameter CB = 4, C = 15                // bins por canal y canales
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 ent_val,    // un bin del espectro por ciclo
  input  wire [$clog2(N)-1:0] ent_k,
  input  wire [WP-1:0]        ent_pot,
  output reg                  det_val,    // un bin decidido
  output reg  [$clog2(N)-1:0] det_k,
  output reg                  det,
  output reg                  ocu_val,    // un ciclo: máscara lista
  output reg  [C-1:0]         ocu_mask,   // bit c-1: canal c ocupado
  output reg                  ocupado     // barriendo: no mandes otro espectro
);
  localparam B = $clog2(N), S = $clog2(2 * H + 1), WZ = WP + $clog2(2 * H);

  // ---- memoria del espectro (escritura del flujo, lectura síncrona: BRAM)
  reg  [WP-1:0] mem [0:N-1];
  always @(posedge clk)
    if (ent_val) mem[ent_k] <= ent_pot;

  // ---- etapa 0: bin k, lectura s (0: la celda; 1..H: izquierda; H+1..2H: derecha)
  reg  [B-1:0] k, dir;
  reg  [S-1:0] s;
  reg          v0, pri0, ult0, izq0;
  reg  [B-1:0] k0;
  wire [B-1:0] izq = k - G[B-1:0] - s;
  wire [B-1:0] der = k + G[B-1:0] + (s - H[S-1:0]);
  always @(posedge clk) begin
    v0 <= 1'b0;
    if (rst) ocupado <= 1'b0;
    else if (!ocupado) begin
      if (ent_val && ent_k == N - 1) begin
        ocupado <= 1'b1;  k <= KMIN;  s <= 0;
      end
    end else begin
      v0   <= 1'b1;
      dir  <= (s == 0) ? k : (s <= H) ? izq : der;   // índice módulo N: B bits
      pri0 <= (s == 0);
      izq0 <= (s <= H);                  // referencia de la izquierda
      ult0 <= (s == 2 * H);
      k0   <= k;
      if (s == 2 * H) begin
        s <= 0;
        if (k == KMAX) ocupado <= 1'b0;
        else           k <= k + 1'b1;
      end else
        s <= s + 1'b1;
    end
  end

  // ---- etapa 1: lectura
  reg  [WP-1:0] q;
  reg           v1, pri1, ult1, izq1;
  reg  [B-1:0]  k1;
  always @(posedge clk) begin
    q  <= mem[dir];
    v1 <= v0 && !rst;  pri1 <= pri0;  ult1 <= ult0;  k1 <= k0;  izq1 <= izq0;
  end

  // ---- etapa 2: Y = la celda; zi y zd, las sumas de cada lado
  reg  [WP-1:0] y;
  reg  [WZ-2:0] zi, zd;
  reg           fin2;
  reg  [B-1:0]  k2;
  always @(posedge clk) begin
    if (v1) begin
      if (pri1) begin
        y <= q;  zi <= 0;  zd <= 0;
      end else if (izq1)
        zi <= zi + q;
      else
        zd <= zd + q;
    end
    fin2 <= v1 && ult1 && !rst;
    k2   <= k1;
  end
  wire [WZ-1:0] z = (zi < zd) ? {zi, 1'b0} : {zd, 1'b0};   // 2·min

  // ---- etapa 3: los dos lados de la comparación (un producto: DSP)
  reg  [WP+FT-1:0] lado_y;
  reg  [WZ+WT-1:0] lado_z;
  reg              fin3;
  reg  [B-1:0]     k3;
  always @(posedge clk) begin
    lado_y <= {y, {FT{1'b0}}};
    lado_z <= z * TQ[WT-1:0];
    fin3   <= fin2 && !rst;
    k3     <= k2;
  end

  // ---- etapa 4: decisión y máscara
  reg [N/2-1:0] dets;
  reg           cierra;
  integer c;
  always @(posedge clk) begin
    det_val <= fin3 && !rst;
    det_k   <= k3;
    det     <= (lado_y > lado_z);
    if (rst) dets <= 0;
    else if (fin3) dets[k3] <= (lado_y > lado_z);
    cierra  <= fin3 && (k3 == KMAX) && !rst;
    ocu_val <= cierra;
    if (cierra)
      for (c = 1; c <= C; c = c + 1)
        ocu_mask[c-1] <= dets[CB*c-1] | dets[CB*c] | dets[CB*c+1];
  end
endmodule
