module fifo_casi_llena #(
  parameter W = 8,
  parameter AW = 4,
  parameter UMBRAL = 12
) (
  input clk,
  input rst,
  input esc, // escritura
  input [W-1:0] din, // dato a escribir (se ignora si llena)
  output reg lee, // lectura
  output reg [W-1:0] dout, // dato leído (un ciclo después de lee)
  output reg valido, // el dato es válido (un ciclo después de lee)
  output reg llena, // la FIFO está llena
  output reg casi_llena, // la ocupación es mayor o igual a UMBRAL
  output reg vacia, // la FIFO está vacía
  output reg [AW-1:0] ocupacion // diferencia de punteros (AW+1 bits)
);

// registros internos
reg [(2*W)-1:0] mem;
reg [AW-1:0] pe, pl;

// salidas combinacionales
assign llena = (pe == pl ^ W);
assign casi_llena = ocupacion >= UMBRAL;
assign vacia = pe == pl;
assign ocupacion = (pe - pl) % ((2 * W));

always @(posedge clk)
begin
  if (rst)
    begin
      mem <= '0;
      pe <= '0;
      pl <= '0;
      valido <= 1'b0; // inicializa a 0 cuando se resetea
    end
  else
    begin
      lee <= 1'b0;
      dout <= '0;
      if (esc && !llena)
        mem[pe] <= din;
      pe <= (pe + (esc || (!valido && !llena))) % ((2 * W));
      pl <= (pl + lee) % ((2 * W));
      valido <= lee;
      dout <= mem[(pl + 1) % ((2 * W))];
    end
end

assign casi_llena = ocupacion >= UMBRAL;

endmodule
