// FIFO síncrona en VHDL-2005: la misma entidad que rtl/fifo_sincrona.v.
module fifo_sincrona (
  input clk,
  input rst,
  input esc,
  input [W-1:0] din,
  input lee,
  output reg [W-1:0] dout,
  output reg valido,
  output reg llena,
  output reg vacia,
  output reg [AW-1:0] ocupacion);

// Generadores de parámetros
parameter W = 8;    // bits por palabra
parameter AW = 4;   // bits de dirección

// Memoria FIFO
reg [W-1:0] mem [2**AW - 1:0];

// Contadores
reg unsigned [AW-1:0] pe, pl;

// Estados del sistema
reg e, l, ll, va;

initial begin
  $readmemh("fifo.hex", mem);
end

always @(posedge clk) begin
  // Actualiza los contadores
  if (rst == 1'b1) begin
    pe <= '0;
    pl <= '0;
    valido <= '0;
  end else begin
    pe <= pe + e ? {pe[AW-2:0], 1'b1} : pe;
    pl <= pl + l ? {pl[AW-2:0], 1'b1} : pl;
    valido <= l;
  end

  // Actualiza la memoria FIFO
  if (e == 1'b1) begin
    mem[to_integer(pe)] <= din;
  end

  // Actualiza las salidas del sistema
  vacia <= va;
  llena <= ll;
  ocupacion <= pe - pl;

  // Actualiza el valor de la salida 'dout' si se está leyendo y no está vacía
  if (l == 1'b1) begin
    dout <= mem[to_integer(pl)];
  end
end

// Definición de las entradas del sistema
assign e = esc & ~llena;
assign l = lee & ~vacía;

// Definición de los estados del sistema
assign va = (pe == pl);
assign ll = (pe == ({~pl[AW], pl[AW-1:0]}));

endmodule

// Generadores de parámetros
parameter W = 8;    // bits por palabra
parameter AW = 4;   // bits de dirección

// Definición de los anchos de las entradas y salidas del sistema
localparam W = 8;
localparam AW = 4;

// Definición de la memoria FIFO
reg [W-1:0] mem [2**AW - 1:0];

// Contadores
reg unsigned [AW-1:0] pe, pl;

// Estados del sistema
reg e, l, ll, va;
