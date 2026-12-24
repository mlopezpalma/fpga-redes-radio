module biquad (
  input wire clk, rst, val_ent,
  input wire [15:0] x,
  input wire [34:0] b0, b1, b2, a1, a2,
  input wire modo, re, sat,
  output reg val_sal,
  output reg [15:0] y,
  output reg desb
);
  localparam FC = 36;
  localparam WA = 39;
  localparam WS = 40;

  reg [15:0] x0, x1, x2, yr, y2;
  wire [WA-1:0] ff;
  reg [FC+1:0] e1, e2;
  reg v1, v2;

  always @(posedge clk) begin
    if (rst) begin
      x0 <= 16'b0; x1 <= 16'b0; x2 <= 16'b0;
      ff <= 39'b0;
      e1 <= 18'b0; e2 <= 18'b0;
      v1 <= 0; v2 <= 0;
    end else if (val_ent) begin
      x0 <= x; x1 <= x0; x2 <= x1;
      v1 <= val_ent;
    end

    ff <= {{b0[34:0], b0[34]}, {b1[34:0], b1[34]}, {b2[34:0], b2[34]}} + (x0 << 35) + (x1 << 35) + (x2 << 35);

    v2 <= val_ent;

    if (!rst && v2) begin
      reg [WA+1:0] acc;
      wire [WA-1:0] desv, suma;
      assign acc = ff - {{a1[34:0], a1[34]}, {a2[34:0], a2[34]}} - (yr << 35) - (y2 << 35);
      if (re) begin
        assign acc += (e1 << 36) - (e2 >> 9);
      end

      desv = {{FC+2{1'b0}}, 1'b0};
      if (acc[WA-1]) begin
        desv = {{FC+4{1'b0}}, 1'b1} - 1;
      end else if (!modo) begin
        desv = {{FC+3{1'b0}}, 1'b0};
      end

      assign suma = {acc[WA], acc[(WA-2):0]} + desv;
      wire [WS-1:0] s;
      assign s = suma[(WS-1):(W-1)];
      reg [FC+1:0] e;
      assign e = {{2'b0, s[(FC-1):0]}, ~suma[(FC+1):(FC)]} - desv[(FC+1):(FC)];

      if (s != {WS-W{yr[W-1]}}) begin
        yr <= {{(WS-W){1'b1}}, s[W-1:0]};
        y2 <= yr;
        e1 <= e;
        e2 <= e1;
        desb <= 1;
      end else begin
        yr <= {s[(W-1):0]};
        y2 <= yr;
        e1 <= e;
        e2 <= e1;
        desb <= 0;
      end

    end

    val_sal <= (rst) ? 0 : v2;

    if (!rst) begin
      yr <= 16'b0; y2 <= 16'b0; desb <= 0;
      e1 <= 18'b0; e2 <= 18'b0;
    end

  end
endmodule
