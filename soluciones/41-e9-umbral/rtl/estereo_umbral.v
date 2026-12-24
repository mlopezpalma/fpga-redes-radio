// Solución del ejercicio 36.9: 41a con un umbral de confianza.
// Si la SAD mínima pasa de UMBRAL, la disparidad no es fiable: sale
// fiable_s = 0 y disp_s = 0. Un registro más: latencia 7 + log2(D).
module estereo_umbral #(
  parameter ANCHO  = 160,
  parameter D      = 16,
  parameter DW     = $clog2(D),
  parameter UMBRAL = 300
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          val_e,
  input  wire          sof_e,
  input  wire [7:0]    izq_e,
  input  wire [7:0]    der_e,
  output reg           val_s,
  output reg           sof_s,
  output reg           fiable_s,
  output reg  [DW-1:0] disp_s,
  output reg  [11:0]   sad_s
);
  wire          v, s, k;
  wire [DW-1:0] d;
  wire [11:0]   c;
  estereo_sad #(.ANCHO(ANCHO), .BPP(8), .D(D)) u_sad (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e), .izq_e(izq_e),
    .der_e(der_e), .val_s(v), .sof_s(s), .dentro_s(k), .disp_s(d),
    .sad_s(c));
  wire ok = k && (c <= UMBRAL);
  always @(posedge clk) begin
    val_s    <= v & ~rst;
    sof_s    <= s;
    fiable_s <= ok;
    disp_s   <= ok ? d : {DW{1'b0}};
    sad_s    <= c;
  end
endmodule
