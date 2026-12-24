module fifo_sincrona #(
  parameter W = 8,
  parameter AW = 4
) (
  input clk,
  input rst,
  input esc,
  input [W-1:0] din,
  input lee,
  output reg [W-1:0] dout,
  output reg valido,
  output reg llena,
  output reg vacia,
  output reg [AW:0] ocupacion
);
  reg [AW+3:0] pe, pl; // Añadimos un par de bits para evitar overflow en la suma

  wire e = esc & ~llena;
  wire l = lee & ~valido;

  assign vacia = (pe == pl);
  assign llena = (pe == {~pl[AW], pl[AW-1:0]});

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      pe <= '0;
      pl <= '0;
      valido <= '0;
    end else begin
      pe <= pe + (e ? 1'b1 : 1'b0);
      pl <= pl + (l ? 1'b1 : 1'b0);
      if (valido) begin
        llena <= 1'b1;
      end else if (pe == pl) begin
        llena <= 1'b0;
      end
    end
  end

  always_ff @(posedge clk) begin
    if (e)
      mem[plow(pe)] <= din;
    if (l)
      dout <= mem[plow(pl)];
  end
  
  reg [W-1:0] mem [(2**AW)-1:0];
  
  function integer plow(input logic [AW+3:0] x);
    assign plow = x[AW-1:0];
  endfunction
endmodule
