// FIFO síncrona de 2^AW palabras de W bits: un reloj, punteros con un
// bit de vuelta y memoria de lectura síncrona (la síntesis usa una BRAM).
module fifo_sincrona #(
  parameter W  = 8,           // bits por palabra
  parameter AW = 4            // bits de dirección: 2^AW palabras
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          esc,       // escribe din (se ignora si llena)
  input  wire [W-1:0]  din,
  input  wire          lee,       // lee (se ignora si vacia)
  output reg  [W-1:0]  dout,      // el dato leído, un ciclo después
  output reg           valido,    // dout es nuevo en este ciclo
  output wire          llena,
  output wire          vacia,
  output wire [AW:0]   ocupacion
);
  reg [W-1:0] mem [0:(1<<AW)-1];
  reg [AW:0]  pe, pl;         // punteros de escritura y lectura

  wire e = esc & ~llena;
  wire l = lee & ~vacia;
  assign ocupacion = pe - pl;                      // módulo 2^(AW+1)
  assign vacia = (pe == pl);
  assign llena = (pe == {~pl[AW], pl[AW-1:0]});    // otra vuelta, misma casilla

  always @(posedge clk)                            // puerto de escritura
    if (e)
      mem[pe[AW-1:0]] <= din;

  always @(posedge clk)                            // puerto de lectura
    if (l)
      dout <= mem[pl[AW-1:0]];

  always @(posedge clk)
    if (!(rst)) begin
      pe     <= 0;
      pl     <= 0;
      valido <= 1'b0;
    end else begin
      pe     <= pe + e;
      pl     <= pl + l;
      valido <= l;
    end
endmodule
