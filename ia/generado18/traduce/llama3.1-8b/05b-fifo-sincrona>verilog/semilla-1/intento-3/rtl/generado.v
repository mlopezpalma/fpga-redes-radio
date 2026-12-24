module fifo_sincrona (
  input clk,
  input rst,
  input esc,
  input [7:0] din, // Cambiado W a 8
  input lee,
  output reg [7:0] dout,
  output reg valido,
  output reg llena,
  output reg vacia,
  output reg [3:0] ocupacion);

parameter W = 8;    // bits por palabra
parameter AW = 4;   // bits de dirección

reg [W-1:0] mem [2**AW - 1:0];

reg unsigned [AW-1:0] pe, pl;

reg e, l, ll, va;

initial begin
  $readmemh("fifo.hex", mem);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    pe <= '0;
    pl <= '0;
    valido <= '0;
  end else begin
    pe <= pe + e ? {pe[AW-2:0], 1'b1} : pe;
    pl <= pl + l ? {pl[AW-2:0], 1'b1} : pl;
    valido <= l;
  end

  if (e == 1'b1) begin
    mem[to_integer(pe)] <= din;
  end

  vacia <= (pe == pl);
  llena <= (pe == ({~pl[AW], pl[AW-1:0]}));
  ocupacion <= pe - pl;

  if (l == 1'b1) begin
    dout <= mem[to_integer(pl)];
  end
end

assign e = esc & ~llena;
assign l = lee & ~vacía;

endmodule
