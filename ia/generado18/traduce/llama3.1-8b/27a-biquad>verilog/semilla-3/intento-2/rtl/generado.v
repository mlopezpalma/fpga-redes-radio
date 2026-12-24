module biquad (
  clk,
  rst,
  val_ent,
  x,
  b0,
  b1,
  b2,
  a1,
  a2,
  modo,
  re,
  sat,
  val_sal,
  y,
  desb
);

parameter W = 16;
parameter C = 18;

input clk;
input rst;
input val_ent;
input [W-1:0] x;
input [C-1:0] b0, b1, b2, a1, a2;
input modo, re, sat;
output val_sal;
output reg signed [W-1:0] y;
output desb;

reg signed [WA-1:0] ff;
reg signed [FC+1:0] e1, e2;
reg v1, v2;
reg signed [WS-1:0] s_desv; // Cambiado el nombre de la variable

parameter FC = C - 2;
parameter WA = W + C + 3;
parameter WS = WA + 1 - FC;

always @(posedge clk)
begin
  if (rst == 1) begin
    x0 <= '0;
    x1 <= '0;
    x2 <= '0;
  end else if (val_ent == 1) begin
    x0 <= x;
    x1 <= x0;
    x2 <= x1;
  end

  v1 <= '0 when rst == 1 else val_ent;

  if (v1 == 1) begin
    ff <= {b0 * x0, b1 * x1, b2 * x2};
  end

  v2 <= '0 when rst == 1 else v1;

  acc <= ff - {a1 * y, a2 * y2};

  if (re == 1) begin
    acc <= acc + shift_left(e1, 1) - e2;
  end

  case (modo)
    1: desv <= '0;
    default: desv <= shift_left({1'b1}, FC-1);
  endcase

  suma <= {acc, desv};

  s_desv <= suma[WA+:WS]; // Cambiado el nombre de la variable

  e <= ({'00', suma[C-2:C]} - desv[C+1+:FC+1]);

  fuera <= (s_desv[WS-1] != s_desv[WS-1:W]); // Cambiado el nombre de la variable

  if (rst == 1) begin
    y <= '0;
    y2 <= '0;
    desb <= '0;
    e1 <= '0;
    e2 <= '0;
  end else if (v2 == 1) begin
    if (fuera && sat == 1) begin
      y <= ~s_desv[WS-1]; // máximo o mínimo
      y[W-1] <= s_desv[WS-1];
    end else begin
      y <= s_desv[W-1:0];
    end

    y2 <= y;
    e1 <= e;
    e2 <= e1;
    desb <= 1'b1 when fuera else 1'b0;

    val_sal <= '0 when rst == 1 else v2;
  end
end

reg signed [WA-1:0] acc, suma;
reg signed [WS-1:0] s_desv; // Cambiado el nombre de la variable
reg signed [FC+1:0] e;
reg signed [W-1:0] x0, x1, x2, y2;

initial begin
  $readmemh("biquad.hex", ff);
end

endmodule
