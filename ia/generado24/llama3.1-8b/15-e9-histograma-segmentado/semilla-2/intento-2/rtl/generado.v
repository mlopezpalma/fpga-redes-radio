module histograma(
  input clk,
  input rst,
  input val,
  input [B-1:0] dato,
  input lee,
  input [B-1:0] dir,
  output reg [W-1:0] cuenta,
  output reg val_cuenta,
  output reg listo
);

reg borrando;
reg ptr;
reg q;

reg a1, v1, r1;
reg a2, v2, r2;
reg c2;

reg aw, nw, vw;

wire [B-1:0] ra;

parameter MAX = (1 << W) - 1;

always @(posedge clk) begin
  if (rst)
    borrando <= 1'b1;
  else begin
    if (borrando == 1'b1)
      ptr <= (ptr + 1'b1) % ((1 << B) - 1'b1);
    if (!lee && val)
      q <= dato;
    c2 <= v2 ? MAX : (c2 == MAX ? MAX : c2 + 1);
    we <= borrando || v2;
    wa <= borrando ? ptr : a2;
    wd <= borrando ? NW : None;
    if (we && wa == a1)
      viejo <= wd;
    else if (vw && aw == a1)
      viejo <= nw;
    else
      viejo <= q;
    ra <= dato when (val) else dir;
    listo <= r1 || v2;
  end
end

always @(posedge clk) begin
  if (rst)
    val_cuenta <= 0;
  else begin
    if (we && wa == a1)
      cuenta <= wd;
    else if (vw && aw == a1)
      cuenta <= nw;
    else
      cuenta <= q;
  end
end

reg [W-1:0] NW;

always @(posedge clk) begin
  if (rst)
    borrando <= 1'b1, ptr <= 0, listo <= 0, v1 <= 0, r1 <= 0, v2 <= 0, r2 <= 0, vw <= 0;
  else begin
    if (borrando == 1'b1)
      borrando <= 1'b0, listo <= 1'b1;
  end
end

reg [W-1:0] viejo;

always @(posedge clk) begin
  if (!we && !vw)
    nw <= None;
  else
    nw <= wd;
end

endmodule
