// Ejercicio 11 del capítulo 2: la RAM de 02b sin el registro de salida.
// El dato sale un ciclo después de la dirección (latencia 1).
module ram #(
  parameter AW = 10,  // bits de dirección: 2^AW palabras
  parameter W  = 16   // bits por palabra
) (
  input  wire          clk,
  input  wire          rst,    // solo borra la validez de la lectura
  input  wire          we,     // escribe wdata en waddr
  input  wire [AW-1:0] waddr,
  input  wire [W-1:0]  wdata,
  input  wire          re,     // lee raddr
  input  wire [AW-1:0] raddr,
  output reg  [W-1:0]  rdata,
  output reg           rval    // rdata es la lectura pedida un ciclo antes
);
  reg [W-1:0] mem [0:(1<<AW)-1];

  // puerto de escritura
  always @(posedge clk)
    if (we)
      mem[waddr] <= wdata;

  // puerto de lectura: lee el valor anterior si se escribe a la vez
  always @(posedge clk) begin
    if (re)
      rdata <= mem[raddr];
    rval <= rst ? 1'b0 : re;
  end
endmodule
