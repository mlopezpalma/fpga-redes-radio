module fifo_sincrona (
  input  clk,
  input  rst,
  input  esc,
  input  [W-1:0] din,
  input  lee,
  output reg [W-1:0] dout,
  output reg valido,
  output reg llena,
  output reg vacia,
  output reg [AW-1:0] ocupacion
);

parameter W = 8; // bits por palabra
parameter AW = 4; // bits de dirección

reg [W-1:0] mem [2**AW - 1 : 0];
reg [AW-1:0] pe, pl;
reg e, ll;

always @(posedge clk) begin
  if (rst) begin
    pe <= {AW{1'b0}};
    pl <= {AW{1'b0}};
    valido <= 1'b0;
    llena <= 1'b0;
    vacia <= 1'b1;
  end else begin
    valido <= lee && !vacia;
    
    if (esc && !llena) begin
      mem [pe] <= din;
      pe <= pe + {1'b0, e};
    end
    
    if (lee && !valido) begin
      dout <= mem [pl];
      pl <= pl + {1'b0, lee};
    end
    
    llena <= (pe == {~pl[AW], pl[AW-1:0]});
    vacia <= !(pe == pl);
  end
end

assign ocupacion = pe - pl;

initial begin
  $readmemh("data.hex", mem);
end
