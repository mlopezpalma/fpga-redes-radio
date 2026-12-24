// FIFO síncrona de 05b con una salida casi_llena: ocupación >= UMBRAL.
// Sale de los mismos registros que llena, sin latencia añadida.
module fifo_casi_llena #(
  parameter W  = 8,           // bits por palabra
  parameter AW = 4,           // bits de dirección: 2^AW palabras
  parameter UMBRAL = 12       // casi_llena desde esta ocupación
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          esc,       // escribe din (se ignora si llena)
  input  wire [W-1:0]  din,
  input  wire          lee,       // lee (se ignora si vacia)
  output reg  [W-1:0]  dout,      // el dato leído, un ciclo después
  output reg           valido,    // dout es nuevo en este ciclo
  output wire          llena,
  output wire          casi_llena,
  output wire          vacia,
  output wire [AW:0]   ocupacion
);
  reg [W-1:0] mem [0:(1<<AW)-1];
  reg [AW:0]  pe, pl;         // punteros de escritura y lectura

  wire e = esc & ~llena;
  wire l = lee & ~vacia;
  assign ocupacion = pe - pl;                      // módulo 2^(AW+1)
  assign vacia = (pe == pl);
  assign casi_llena = (ocupacion >= UMBRAL);
  assign llena = (pe == {~pl[AW], pl[AW-1:0]});    // otra vuelta, misma casilla

  always @(posedge clk)                            // puerto de escritura
    if (e)
      mem[pe[AW-1:0]] <= din;

  always @(posedge clk)                            // puerto de lectura
    if (l)
      dout <= mem[pl[AW-1:0]];

  always @(posedge clk)
    if (rst) begin
      pe     <= 0;
      pl     <= 0;
      valido <= 1'b0;
    end else begin
      pe     <= pe + e;
      pl     <= pl + l;
      valido <= l;
    end
endmodule
