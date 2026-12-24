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
  output reg [AW-1:0] ocupacion
);

parameter W = 8; // bits por palabra
parameter AW = 4; // bits de dirección

reg [AW-1:0] pe, pl;
reg e, l, ll, va;

initial begin
  $readmemh("fifo.hex", mem);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    pe <= {AW{1'b0}};
    pl <= {AW{1'b0}};
    valido <= 1'b0;
    vacia <= 1'b1;
    llena <= 1'b0;
  end else begin
    e = esc & ~llena;
    l = lee & ~valido;
    va = (pe == pl);
    ll = (pe == {{~pl[AW]},{pl[AW-1:0]}});

    if (e == 1'b1) begin
      mem[to_integer({pe, W{1'b0}})] <= din;
    end

    if (l == 1'b1) begin
      dout <= mem[to_integer({pl, W{1'b0}})];
    end

    if (va == 1'b1) begin
      valido <= l;
    end else begin
      pe[AW-2:0] <= pe[AW-2:0];
      pe[AW-1] <= e;
      pl[AW-2:0] <= pl[AW-2:0];
      pl[AW-1] <= l;
      valido <= l;
    end
  end
end

assign vacia = va;
assign llena = ll;

always_comb begin
  if (va) begin
    ocupacion = {AW{1'b0}};
  end else begin
    ocupacion = ({AW{1'b0}} + pe) - {AW{1'b0}};
  end
end

endmodule
