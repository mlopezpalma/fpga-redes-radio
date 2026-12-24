module biquad (
    input clk,
    input rst,
    input val_ent,
    input [15:0] x,
    input [34:0] b0, b1, b2, a1, a2,
    input modo,
    input re,
    input sat,
    output reg val_sal,
    output [15:0] y,
    output desb
);
  localparam W = 16;
  localparam C = 18;
  localparam FC = C - 2;
  localparam WA = W + C + 3;
  localparam WS = WA + 1 - FC;

  reg [WA-1:0] ff;
  reg [FC+1:0] e1, e2;
  reg v1, v2;
  reg [WA-1:0] x0, x1, x2, yr, y2;
  reg [WS-1:0] s;
  reg [FC+1:0] acc, desv, suma;
  reg fuera;
  reg [35:0] desv_v;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      x0 <= 16'b0; x1 <= 16'b0; x2 <= 16'b0;
      ff <= 38'd0;
      e1 <= 17'd0; e2 <= 17'd0;
      v1 <= 1'b0; v2 <= 1'b0;
      yr <= 16'd0; y2 <= 16'd0;
      desb <= 1'b0;
    end else if (val_ent) begin
      x0 <= x;
      x1 <= x0;
      x2 <= x1;
      v1 <= val_ent;
      v2 <= val_ent;
    end

    ff <= b0 * x0 + b1 * x1 + b2 * x2;
    if (re) begin
      ff <= ff + {1'b0, e1} - {1'b0, e2};
    end

    acc <= ff - a1 * yr - a2 * y2;
    desv_v = {{WA{1'b0}}, 1'b1} - {{WA-FC{1'b0}}, 1'b1};
    if (modo) begin
      if (acc[WA-1]) begin
        desv <= desv_v;
      end else begin
        desv <= {1'b0, {WA-FC{1'b0}}, 1'b1};
      end
    end else begin
      desv <= {1'b0, {WA-FC{1'b0}}, 1'b1} >> 1;
    end

    suma <= {{WA+1{acc[WA]}}, acc} + desv;
    s <= suma[WS-1:W];
    e <= {suma[W-1:0], ~desv[FC+1:0]};
    fuera = (s[WS-W-1:0] != 'b0) && (s[WS-1]);

    if (val_ent) begin
      yr <= s[W-1:0];
      y2 <= yr;
      e1 <= e;
      e2 <= e1;
      desb <= fuera ? 1'b1 : 1'b0;
    end

    val_sal <= v2 & ~rst;
  end
endmodule
