module fifo_sincrona (
  input  clk,
  input  rst,
  input  esc,
  input  [W-1:0] din,
  input  lee,
  output [W-1:0] dout,
  output valido,
  output llena,
  output vacia,
  output [AW-1:0] ocupacion
);

parameter W = 8; // bits por palabra
parameter AW = 4; // bits de dirección

reg [W-1:0] mem [2**AW - 1 : 0];
reg [AW-1:0] pe, pl;
reg valido_reg, llena_reg, vacia_reg;

always @(posedge clk) begin
  if (rst) begin
    pe <= {AW{1'b0}};
    pl <= {AW{1'b0}};
    valido_reg <= 1'b0;
  end else begin
    valido_reg <= lee && !vacia_reg;
    
    if (esc && !llena_reg) begin
      mem [pe] <= din;
    end
    
    if (lee && !valido_reg) begin
      dout <= mem [pl];
    end
    
    pe <= pe + {1'b0, e};
    pl <= pl + {1'b0, lee};
  end
end

assign valido = valido_reg;
assign llena = !llena_reg;
assign vacia = vacia_reg;
assign ocupacion = pe - pl;

reg [AW-1:0] ll;
reg e;

always @* begin
  ll <= (pe == {~pl[AW], pl[AW-1:0]});
  e <= esc && !ll;
end

wire va = (pe != pl);

assign vacia_reg = va;
assign llena_reg = ll;
