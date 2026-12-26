module fifo_casi_llena #(
  parameter W = 8,
  parameter AW = 4,
  parameter UMBRAL = 12
) (
  input clk, rst,
  input esc, din,
  output llena, vacia, casi_llena,
  output [AW-1:0] ocupacion,
  input lee,
  output [W-1:0] dout,
  output valido
);

reg [(2*W)-1:0] mem;
reg [(AW+1):0] pe, pl;
reg llena, vacia, casi_llena;
reg [AW-1:0] ocupacion;
reg [W-1:0] dout;
reg valido;

always @(posedge clk) begin
  if (rst) begin
    pe <= '0;
    pl <= '0;
    llena <= 0;
    vacia <= 1'b1;
    casi_llena <= 0;
    ocupacion <= 0;
    valido <= 0;
    dout <= 0;
  end else begin
    if (esc && !llena) begin
      mem[pe] <= din;
      pe <= pe + 1;
    end
    if (lee && !vacia) begin
      dout <= mem[pl];
      valido <= 1'b1;
      pl <= pl + 1;
    end else begin
      valido <= 1'b0;
    end
  end
end

assign llena = pe == pl ^ (2*W);
assign vacia = pe == pl;
assign casi_llena =ocupacion >= UMBRAL;
assign ocupacion = pe - pl;

endmodule
