// Capa convolucional 3x3 en flujo: ventana3x3 de 33a, CI canales de entrada,
// CO de salida, pesos de 8 bits con signo, ReLU y requantización a 8 bits.
// Plegado: 9*PI*PO productos por ciclo; cada ventana pide F = (CI/PI)*(CO/PO)
// ciclos, y los píxeles de entrada deben llegar separados F ciclos o más.
// Salida: los CO canales de un píxel juntos (canal o en [8*o +: 8]), solo
// donde la ventana cae entera (convolución válida); sof_s marca el primero.
module conv3x3 #(
  parameter ANCHO = 28,
  parameter CI = 1, parameter CO = 4,      // canales de entrada y de salida
  parameter PI = 1, parameter PO = 1,      // canales de entrada y salida por ciclo
  parameter CAPA = 1                       // tablas c<CAPA>_pesos.hex, _req.hex
) (
  input  wire            clk,
  input  wire            rst,
  input  wire            val_e,
  input  wire            sof_e,
  input  wire [8*CI-1:0] pix_e,
  output reg             val_s,
  output reg             sof_s,
  output reg  [8*CO-1:0] pix_s
);
  localparam NI = CI / PI, NO = CO / PO, F = NI * NO;
  localparam KW = (F > 1) ? $clog2(F) : 1;
  localparam WROM = 9 * PI * PO * 8;       // pesos de un paso
  localparam WA = 17 + $clog2(9 * CI);     // acumulador sin desbordamiento
  localparam WS = 16 + $clog2(9 * PI);     // suma de los 9*PI productos de un paso
  localparam WP = WA + 17;                 // acc * m0
  localparam BPP = 8 * CI;

  // ventana de 33a: 9 píxeles de CI canales
  wire vv, vs, vd;
  wire [9*BPP-1:0] ventana;
  ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) u_ventana (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e), .pix_e(pix_e),
    .val_s(vv), .sof_s(vs), .dentro(vd), .ventana(ventana));

  // tablas: pesos por paso y {desp, m0, sesgo} por grupo de salida
  reg [WROM-1:0]   rom_w [0:F-1];
  reg [54*PO-1:0]  rom_r [0:NO-1];
  generate
    if (CAPA == 1) begin : t1
      initial begin
        $readmemh("c1_pesos.hex", rom_w); $readmemh("c1_req.hex", rom_r);
      end
    end else begin : t2
      initial begin
        $readmemh("c2_pesos.hex", rom_w); $readmemh("c2_req.hex", rom_r);
      end
    end
  endgenerate

  // secuenciador: guarda la ventana y recorre los F pasos k = og*NI + ig
  reg [9*BPP-1:0] win;
  reg [KW-1:0]    k;
  reg [KW-1:0]    ig, og;
  reg             act, prim, sof_w;
  always @(posedge clk) begin
    if (vv && vs) prim <= 1'b1;                       // empieza una imagen
    if (vv && vd) begin                               // ventana completa
      win <= ventana; k <= 0; ig <= 0; og <= 0; act <= 1'b1;
      sof_w <= prim || vs; prim <= 1'b0;
    end else if (act) begin
      k  <= (k == F - 1) ? 0 : k + 1'b1;
      ig <= (ig == NI - 1) ? 0 : ig + 1'b1;
      if (ig == NI - 1) og <= (og == NO - 1) ? 0 : og + 1'b1;
      if (k == F - 1) act <= 1'b0;
    end
    if (rst) begin act <= 1'b0; prim <= 1'b0; end
  end

  // etapa A: los PI canales del paso ig en los 9 píxeles, y sus pesos
  reg [9*PI*8-1:0] xa;
  reg [WROM-1:0]   wk;
  reg              va, pra, ula, fina, sofa;
  reg [KW-1:0]     oga;
  integer p, j, q;
  always @(posedge clk) begin
    for (p = 0; p < PI; p = p + 1)
      for (j = 0; j < 9; j = j + 1)
        xa[(p*9 + j)*8 +: 8] <= win[j*BPP + (ig*PI + p)*8 +: 8];
    wk   <= rom_w[k];
    pra  <= (ig == 0);
    ula  <= (ig == NI - 1);
    fina <= (k == F - 1);
    oga  <= og;
    sofa <= sof_w;
    va   <= rst ? 1'b0 : act;
  end

  // etapa M: 9*PI*PO productos de 9 x 8 bits con signo
  reg [9*PI*PO*17-1:0] pm;
  reg                  vm, prm, ulm, finm, sofm;
  reg [KW-1:0]         ogm;
  always @(posedge clk) begin
    for (q = 0; q < PO; q = q + 1)
      for (p = 0; p < PI; p = p + 1)
        for (j = 0; j < 9; j = j + 1)
          pm[((q*PI + p)*9 + j)*17 +: 17] <= $signed({1'b0, xa[(p*9 + j)*8 +: 8]})
                                           * $signed(wk[((q*PI + p)*9 + j)*8 +: 8]);
    {prm, ulm, finm, sofm, ogm} <= {pra, ula, fina, sofa, oga};
    vm <= rst ? 1'b0 : va;
  end

  // etapa S: árbol de sumas de cada canal de salida y lectura de su sesgo
  function signed [WS-1:0] suma(input [9*PI*PO*17-1:0] v, input integer qq);
    integer n;
    begin
      suma = 0;
      for (n = 0; n < 9*PI; n = n + 1)
        suma = suma + $signed(v[(qq*9*PI + n)*17 +: 17]);
    end
  endfunction
  reg [PO*WS-1:0] sm;
  reg [54*PO-1:0] rq;
  reg             vs2, prs, uls, fins, sofs;
  reg [KW-1:0]    ogs;
  always @(posedge clk) begin
    for (q = 0; q < PO; q = q + 1)
      sm[q*WS +: WS] <= suma(pm, q);
    rq <= rom_r[ogm];
    {prs, uls, fins, sofs, ogs} <= {prm, ulm, finm, sofm, ogm};
    vs2 <= rst ? 1'b0 : vm;
  end

  // etapa C: acumulador de WA bits; el primer paso del grupo carga el sesgo
  reg [PO*WA-1:0] acc;
  reg [54*PO-1:0] rqc;
  reg             vc, finc, sofc;
  reg [KW-1:0]    ogc;
  always @(posedge clk) begin
    for (q = 0; q < PO; q = q + 1)
      if (vs2)
        acc[q*WA +: WA] <= (prs ? $signed(rq[q*54 +: WA])
                                : $signed(acc[q*WA +: WA]))
                           + $signed(sm[q*WS +: WS]);
    rqc <= rq;
    {finc, sofc, ogc} <= {fins, sofs, ogs};
    vc <= rst ? 1'b0 : (vs2 && uls);                 // grupo terminado
  end

  // etapas R1-R3: requantización (como 51a) y ReLU con saturación a 8 bits
  reg [PO*WP-1:0] pr, tr;
  reg [54*PO-1:0] rq1;
  reg             v1, fin1, sof1, v2, fin2, sof2, v3, fin3, sof3;
  reg [KW-1:0]    og1, og2;
  reg [8*CO-1:0]  col;
  reg signed [WP-1:0] r;
  always @(posedge clk) begin
    for (q = 0; q < PO; q = q + 1) begin
      pr[q*WP +: WP] <= $signed(acc[q*WA +: WA])
                        * $signed({1'b0, rqc[q*54+32 +: 16]});
      tr[q*WP +: WP] <= $signed(pr[q*WP +: WP]) >>> (rq1[q*54+48 +: 6] - 6'd1);
      r = ($signed(tr[q*WP +: WP]) + 1) >>> 1;
      if (v2)
        col[(og2*PO + q)*8 +: 8] <= (r < 0) ? 8'd0 : (r > 255) ? 8'd255 : r[7:0];
    end
    rq1 <= rqc;
    {fin1, sof1, og1} <= {finc, sofc, ogc};
    {fin2, sof2, og2} <= {fin1, sof1, og1};
    {fin3, sof3}      <= {fin2, sof2};
    v1 <= rst ? 1'b0 : vc;
    v2 <= rst ? 1'b0 : v1;
    v3 <= rst ? 1'b0 : (v2 && fin2);
  end

  // salida: el píxel con sus CO canales
  always @(posedge clk) begin
    if (v3) begin pix_s <= col; sof_s <= sof3; end
    val_s <= rst ? 1'b0 : v3;
  end
endmodule
