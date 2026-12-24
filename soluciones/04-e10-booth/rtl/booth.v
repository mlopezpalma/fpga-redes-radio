// Multiplicador secuencial de Booth de base 4: dos bits del multiplicador
// por ciclo, con dígitos -2..2 que solo piden desplazar y cambiar de signo.
module booth #(
  parameter W = 16                 // par
) (
  input  wire                  clk,
  input  wire                  rst,
  input  wire                  inicio,
  input  wire signed [W-1:0]   a,  // multiplicando
  input  wire signed [W-1:0]   b,  // multiplicador
  output reg                   listo,
  output reg  signed [2*W-1:0] p
);
  reg signed [2*W-1:0] acc, am;    // acumulador y multiplicando desplazado
  reg signed [W:0]     bm;         // multiplicador con un 0 a la derecha
  reg [$clog2(W/2+1)-1:0] n;       // pasos que quedan
  // dígito de Booth: -2*b(2i+1) + b(2i) + b(2i-1)
  reg signed [2*W-1:0] sumando;
  always @(*)
    case (bm[2:0])
      3'b001, 3'b010: sumando = am;
      3'b011:         sumando = am <<< 1;
      3'b100:         sumando = -(am <<< 1);
      3'b101, 3'b110: sumando = -am;
      default:        sumando = 0;
    endcase
  always @(posedge clk) begin
    listo <= 1'b0;
    if (rst)
      n <= 0;
    else if (inicio) begin
      acc <= 0;  am <= a;  bm <= {b, 1'b0};  n <= W / 2;
    end else if (n != 0) begin
      acc <= acc + sumando;
      am  <= am <<< 2;
      bm  <= bm >>> 2;
      n   <= n - 1;
      if (n == 1) begin
        listo <= 1'b1;
        p     <= acc + sumando;
      end
    end
  end
endmodule
