// Ejercicio 11: 32b con la disparidad guardada a la mitad (cnt/2 en 4 bits),
// porque cnt siempre es par. Codificador TMDS de DVI 1.0 en dos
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
  reg  signed [3:0] mcnt;        // cnt/2, de -4 a 4
  wire signed [4:0] mdif = $signed({1'b0, n1q}) - 5'sd4;   // (N1 - N0)/2
  wire signed [4:0] mcnt5 = mcnt;
  wire inv = (mcnt == 0 || mdif == 0) ? ~qm1[8]
           : ((mcnt > 0 && mdif > 0) || (mcnt < 0 && mdif < 0));
  // mitad de la disparidad del carácter: los bits 8 y 9 aportan 0 o ±1
  wire signed [4:0] b89  = (qm1[8] && inv) ? 5'sd1
                         : (!qm1[8] && !inv) ? -5'sd1 : 5'sd0;
  wire signed [4:0] mdisp = (inv ? -mdif : mdif) + b89;
  wire signed [4:0] mcnt_sig = mcnt5 + mdisp;

  always @(posedge clk) begin
    if (rst || !de1) begin
      mcnt <= 0;
      case (rst ? 2'b00 : c1)    // caracteres de control, q[9:0]
        2'b00:   q <= 10'b1101010100;
        2'b01:   q <= 10'b0010101011;
        2'b10:   q <= 10'b0101010100;
        default: q <= 10'b1010101011;
      endcase
    end else begin
      mcnt <= mcnt_sig[3:0];
      q   <= {inv, qm1[8], inv ? ~qm1[7:0] : qm1[7:0]};
    end
  end
endmodule
