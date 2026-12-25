module fifo_casi_llena #(
  parameter AW = 4,
  parameter UMBRAL = 12
) (
  input logic clk,
  input logic rst_n,
  input logic esc,
  input [AW-1:0] din,
  input logic lee,
  output logic valido,
  output logic llena,
  output logic vacia,
  output logic casi_llena,
  output [AW-1:0] dout,
  output [AW:0] ocupacion
);

  // Constantes definidas en la línea de comandos
  localparam D = 1 << AW;

  // Punteros de AW+1 bits
  reg [(AW+1):0] pe, pl;

  // Memoria de BRAM sin reset
  wire [D-1:0] mem [(2*D)-1:0];

  // Salidas combinacionales
  assign llena = (pe == pl ^ D);
  assign vacia = (pe == pl);
  assign casi_llena = (ocupacion >= UMBRAL);

  // Inicialización de los registros
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pe <= 0;
      pl <= 0;
    end
  end

  // Procesamiento de cada ciclo
  always @(posedge clk) begin
    if (esc && !llena()) mem[pe % D] = din;
    if (lee && !vacia()) dout <= mem[pl % D];
    pe <= (pe + esc) % (2*D);
    pl <= (pl + lee) % (2*D);
    valido <= lee;
  end

  // Salidas combinacionales de los registros actuales
  assign ocupacion = (pe - pl) % (2 * D);

endmodule
