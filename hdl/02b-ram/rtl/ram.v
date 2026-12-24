// RAM de doble puerto simple: un puerto escribe y el otro lee, con el
// mismo reloj. La lectura es síncrona y lleva el registro de salida
// opcional de la BRAM: el dato sale dos ciclos después de la dirección.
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
  output reg           rval    // rdata es la lectura pedida 2 ciclos antes
);
  reg [W-1:0] mem [0:(1<<AW)-1];
  reg [W-1:0] q;               // salida de la matriz de la BRAM
  reg         v;

  // puerto de escritura
  always @(posedge clk)
    if (we)
      mem[waddr] <= wdata;

  // puerto de lectura: lee el valor anterior si se escribe a la vez
  always @(posedge clk) begin
    if (re)
      q <= mem[raddr];
    v <= rst ? 1'b0 : re;
    if (v)
      rdata <= q;              // registro de salida de la BRAM
    rval <= rst ? 1'b0 : v;
  end
endmodule
