// Codificador TMDS de DVI 1.0 (figura 3-5 de la norma), segmentado en dos
// etapas. Etapa 1: el byte se convierte en q_m (9 bits) con XOR o XNOR
// encadenadas. Etapa 2: se invierte o no q_m[7:0] según la disparidad
// acumulada cnt, que suma la de cada carácter enviado. Latencia: 2 ciclos.
module tmds (
  input  wire       clk,
  input  wire       rst,
  input  wire       de,          // 1 = píxel visible; 0 = borrado
  input  wire [1:0] c,           // {C1, C0}: control durante el borrado
  input  wire [7:0] d,           // componente de color
  output reg  [9:0] q            // carácter; q[0] sale primero
);
  function [3:0] unos(input [7:0] v);
    integer i;
    begin
      unos = 0;
      for (i = 0; i < 8; i = i + 1) unos = unos + v[i];
    end
  endfunction

  // etapa 1: mínimo de transiciones
  wire [3:0] n1d = unos(d);
  wire       usa_xnor = (n1d > 4) || (n1d == 4 && !d[0]);
  wire [8:0] qm;
  assign qm[0] = d[0];
  genvar i;
  generate
    for (i = 1; i < 8; i = i + 1) begin : cadena
      assign qm[i] = usa_xnor ? ~(qm[i-1] ^ d[i]) : (qm[i-1] ^ d[i]);
    end
  endgenerate
  assign qm[8] = ~usa_xnor;

  reg [8:0] qm1;
  reg [3:0] n1q;                 // unos de qm[7:0]
  reg       de1;
  reg [1:0] c1;
  always @(posedge clk) begin
    qm1 <= qm;
    n1q <= unos(qm[7:0]);
    de1 <= rst ? 1'b0 : de;
    c1  <= rst ? 2'b00 : c;
  end

  // etapa 2: equilibrio de continua
  reg  signed [4:0] cnt;         // disparidad acumulada, de -8 a 8
  wire signed [5:0] dif = $signed({1'b0, n1q, 1'b0}) - 6'sd8;  // N1 - N0
  wire signed [5:0] cnt6 = cnt;
  wire inv = (cnt == 0 || dif == 0) ? ~qm1[8]
           : ((cnt > 0 && dif > 0) || (cnt < 0 && dif < 0));
  // disparidad del carácter que sale: datos, bit 8 y bit 9
  wire signed [5:0] disp = (inv ? -dif : dif) + (qm1[8] ? 6'sd1 : -6'sd1)
                         + (inv ? 6'sd1 : -6'sd1);
  wire signed [5:0] cnt_sig = cnt6 + disp;

  always @(posedge clk) begin
    if (rst || !de1) begin
      cnt <= 0;
      case (rst ? 2'b00 : c1)    // caracteres de control, q[9:0]
        2'b00:   q <= 10'b1101010100;
        2'b01:   q <= 10'b0010101011;
        2'b10:   q <= 10'b0101010100;
        default: q <= 10'b1010101011;
      endcase
    end else begin
      cnt <= cnt_sig[4:0];
      q   <= {inv, qm1[8], inv ? ~qm1[7:0] : qm1[7:0]};
    end
  end
endmodule
