// Ejercicio 10: producto Q(W-F).F, redondeo al par y vuelta (sin
// saturar); desb vale 1 cuando el resultado redondeado no cabe en W bits.
module producto_vuelta #(parameter W = 16, parameter F = 15) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] a,
  input  wire signed [W-1:0] b,
  output reg  signed [W-1:0] y,
  output reg                 desb
);
  reg signed [2*W-1:0] p;
  always @(posedge clk)
    p <= rst ? 0 : a * b;

  // mitad aparte y con signo: p[F] sin signo volvería sin signo la suma
  wire signed [2*W:0]   mitad = (1 <<< (F - 1)) - 1 + p[F];
  wire signed [2*W:0]   r = p + mitad;
  wire signed [2*W-F:0] q = r >>> F;
  // cabe si los bits por encima del signo de y copian el signo
  wire fuera = q[2*W-F:W-1] != {(W-F+2){q[2*W-F]}};
  always @(posedge clk)
    if (rst) begin
      y <= 0;
      desb <= 0;
    end else begin
      y <= q[W-1:0];
      desb <= fuera;
    end
endmodule
