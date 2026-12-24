// Producto en coma fija: a (WA bits, FA fraccionarios) por b (WB, FB),
// redondeado a FO bits fraccionarios y ajustado a WO bits con saturación
// o con vuelta. modo: 0 truncar, 1 al más cercano con empates hacia
// arriba, 2 convergente (empates al par), 3 empates lejos de cero.
module coma_fija #(
  parameter WA = 16, parameter FA = 15,   // a en Q1.15
  parameter WB = 16, parameter FB = 15,   // b en Q1.15
  parameter WO = 16, parameter FO = 15    // y en Q1.15
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 val_ent,    // hay muestra a la entrada
  input  wire signed [WA-1:0] a,
  input  wire signed [WB-1:0] b,
  input  wire [1:0]           modo,       // redondeo
  input  wire                 sat,        // 1 satura, 0 da la vuelta
  output reg                  val_sal,
  output reg  signed [WO-1:0] y,
  output reg                  desb        // el resultado no cabía
);
  localparam WP = WA + WB;          // producto completo: Q(ma+mb).(FA+FB)
  localparam K  = FA + FB - FO;     // bits que se descartan (K >= 1)
  localparam WS = WP + 1 - K;       // bits que quedan tras redondear
  localparam signed [WO-1:0] MAXI = {1'b0, {(WO-1){1'b1}}};
  localparam signed [WO-1:0] MINI = {1'b1, {(WO-1){1'b0}}};
  localparam [WP:0] MEDIO = 1 << (K - 1);   // medio LSB de la salida

  // etapa 1: registros de entrada (los del propio DSP)
  reg signed [WA-1:0] ar;
  reg signed [WB-1:0] br;
  reg [1:0] m1, m2;
  reg s1, s2, v1, v2;
  always @(posedge clk) begin
    ar <= a;  br <= b;  m1 <= modo;  s1 <= sat;
    v1 <= rst ? 1'b0 : val_ent;
  end

  // etapa 2: producto completo de WA + WB bits, sin perder nada
  reg signed [WP-1:0] p;
  always @(posedge clk) begin
    p <= ar * br;  m2 <= m1;  s2 <= s1;
    v2 <= rst ? 1'b0 : v1;
  end

  // etapa 3: redondeo (sumar y desplazar) y saturación
  reg [WP:0] desv;                  // lo que se suma antes de desplazar
  always @(*)
    case (m2)
      2'd0:    desv = 0;                                 // truncar
      2'd1:    desv = MEDIO;                             // empate arriba
      2'd2:    desv = MEDIO - 1 + p[K];                  // empate al par
      default: desv = MEDIO - p[WP-1];                   // lejos de cero
    endcase
  wire signed [WP:0]   suma = {p[WP-1], p} + desv;
  wire signed [WS-1:0] s    = suma[WP:K];                // desplazamiento
  // cabe si todos los bits por encima del signo de y copian el signo
  wire fuera = s[WS-1:WO-1] != {(WS-WO+1){s[WS-1]}};
  always @(posedge clk) begin
    desb    <= fuera;
    y       <= (fuera && s2) ? (s[WS-1] ? MINI : MAXI) : s[WO-1:0];
    val_sal <= rst ? 1'b0 : v2;
  end
endmodule
