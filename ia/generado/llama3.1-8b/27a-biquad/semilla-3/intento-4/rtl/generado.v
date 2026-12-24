module biquad #(
  parameter W = 16,
  parameter C = 18
) (
  input  wire        clk,
  input  wire        rst,
  input  wire [W-1:0] x,
  input  wire        val_ent,
  output reg         val_sal,
  output reg [W+C+2-1:0] y,
  output reg         desb
);

reg [C-2:0] acc;
reg [W-1:0] s;

always @(posedge clk) begin
  if (rst) begin
    val_sal <= 0;
    y <= 0;
    desb <= 0;
    acc <= 0;
    s <= 0;
  end else if (val_ent) begin
    acc <= {acc[C-2:0], x};
    s <= {s[W-1:0], x};
  end else begin
    val_sal <= 1;
    y <= {{(W+C+2){1'b0}}, s} - a1 * y1 - a2 * y2 + b0 * x + b1 * x1 + b2 * x2;
    desb <= (acc > {(C-2){1'b1}}) || ((y >> C) >= 1'b1);
  end
end

wire signed [W-1:0] y1, y2, x1, x2;
assign y1 = y[C-2:0];
assign y2 = y[C-3:0];
assign x1 = s[W-2:0];
assign x2 = s[W-3:0];

reg [W-1:0] b0, b1, b2, a1, a2;
reg [C-2:0] modo, sat, re;

always @(posedge clk) begin
  if (rst) begin
    b0 <= 0;
    b1 <= 0;
    b2 <= 0;
    a1 <= 0;
    a2 <= 0;
    modo <= 0;
    sat <= 0;
    re <= 0;
  end else if (val_ent) begin
    b0 <= x;
    b1 <= x;
    b2 <= x;
    a1 <= x;
    a2 <= x;
    modo <= modo;
    sat <= sat;
    re <= re;
  end
end

wire signed [W-1:0] s1, s2;
assign s1 = (x + b1 * x1 + b2 * x2) - a1 * y1 - a2 * y2;
assign s2 = s1 >> C;

reg [C-2:0] e;

always @(posedge clk) begin
  if (rst) begin
    acc <= 0;
    e <= 0;
  end else if (val_ent) begin
    acc <= {acc[C-2:0], x};
    e <= (s1 > {(C-2){1'b1}}) ? ({(C-2){1'b1}, 1'b1} - s2) : s2;
  end else begin
    y <= {{(W+C+2){1'b0}}, s2};
    desb <= (acc > {(C-2){1'b1}}) || ((s2 >> C) >= 1'b1);
  end
end

assign b0 = x;
assign b1 = x;
assign b2 = x;
assign a1 = x;
assign a2 = x;

wire signed [W-1:0] y3, y4;
assign y3 = {{(W+C+2){1'b0}}, s2};
assign y4 = s2[C+W:C];

endmodule
