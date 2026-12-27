// Gaussiano 5x5 separable en flujo: (1,4,6,4,1)^T (1,4,6,4,1) / 256.
// Una memoria de ANCHO palabras de 4*BPP bits guarda las cuatro líneas de
// encima de cada columna; con ellas y el píxel nuevo sale la suma vertical
// (1,4,6,4,1), y cinco registros de sumas verticales dan la horizontal.
// pix_s = (suma + 128) >> 8; 0 si la ventana no cabe (columna o fila < 4).
// La salida del píxel (y, x) es la de la ventana centrada en (y-2, x-2).
// Latencia: 4 ciclos de val_e a val_s.
module gauss5 #(
  parameter ANCHO = 160,
  parameter BPP = 8,
  parameter AW = $clog2(ANCHO)
) (
  input  wire           clk,
  input  wire           rst,
  input  wire           val_e,
  input  wire           sof_e,
  input  wire [BPP-1:0] pix_e,
  output reg            val_s,
  output reg            sof_s,
  output reg  [BPP-1:0] pix_s
);
  localparam V = BPP + 4;            // suma vertical: hasta 16 (2^BPP - 1)
  localparam H = BPP + 8;            // suma total: hasta 256 (2^BPP - 1)
  reg [4*BPP-1:0] mem [0:ANCHO-1];   // {y-4, y-3, y-2, y-1} de cada columna
`ifndef SYNTHESIS
  integer i;
  initial for (i = 0; i < ANCHO; i = i + 1) mem[i] = 0;
`endif
  reg [AW-1:0] col;
  reg [2:0]    fila;                 // saturada en 4
  wire [AW-1:0] c_act = sof_e ? {AW{1'b0}} : col;
  wire [2:0]    f_act = sof_e ? 3'd0 : fila;
  wire          fin_l = (c_act == ANCHO - 1);
  // etapa 1: lectura de las cuatro líneas de la columna
  reg [4*BPP-1:0] rd;
  reg [BPP-1:0]   pix1;
  reg [AW-1:0]    dir1;
  reg             v1, s1, d1;
  always @(posedge clk) begin
    if (val_e) begin
      rd   <= mem[c_act];
      pix1 <= pix_e;
      dir1 <= c_act;
      d1   <= (c_act >= 4) && (f_act == 3'd4);
      s1   <= sof_e;
      col  <= fin_l ? {AW{1'b0}} : c_act + 1'b1;
      fila <= (fin_l && f_act != 3'd4) ? f_act + 1'b1 : f_act;
    end
    v1 <= val_e;
    if (rst) begin
      col <= 0; fila <= 0; v1 <= 1'b0;
    end
  end
  // etapa 2: escritura (las líneas suben un puesto) y suma vertical
  wire [V-1:0] a = rd[4*BPP-1:3*BPP], b = rd[3*BPP-1:2*BPP];
  wire [V-1:0] c = rd[2*BPP-1:BPP],   d = rd[BPP-1:0], e = pix1;
  reg  [V-1:0] vs;
  reg          v2, s2, d2;
  always @(posedge clk) begin
    if (v1) begin
      mem[dir1] <= {rd[3*BPP-1:0], pix1};
      vs <= a + (b << 2) + (c << 2) + (c << 1) + (d << 2) + e;
      s2 <= s1;
      d2 <= d1;
    end
    v2 <= v1 & ~rst;
  end
  // etapa 3: cinco sumas verticales seguidas (columnas x-4 ... x)
  reg [V-1:0] c0, c1, c2, c3, c4;
  reg         v3, s3, d3;
  always @(posedge clk) begin
    if (v2) begin
      c0 <= c1; c1 <= c2; c2 <= c3; c3 <= c4; c4 <= vs;
      s3 <= s2;
      d3 <= d2;
    end
    v3 <= v2 & ~rst;
  end
  // etapa 4: suma horizontal (1,4,6,4,1) y redondeo
  wire [H-1:0] h = c0 + (c1 << 2) + (c2 << 2) + (c2 << 1) + (c3 << 2) + c4 + 128;
  always @(posedge clk) begin
    pix_s <= d3 ? h[H-1:8] : {BPP{1'b0}};
    val_s <= v3 & ~rst;
    sof_s <= s3;
  end
endmodule
