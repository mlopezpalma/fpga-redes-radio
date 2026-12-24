module biquad (
  input  clk,
  input  rst,
  input  val_ent,
  input [W-1:0] x,
  input [C-1:0] b0, b1, b2, a1, a2,
  input modo, re, sat,
  output val_sal,
  output reg [W-1:0] y,
  output desb
);

parameter FC = C - 2;
parameter WA = W + C + 3;
parameter WS = WA + 1 - FC;

reg [WA-1:0] ff;
reg [FC+1:0] e1, e2;
reg v1, v2;
reg [W-1:0] x0, x1, x2;
reg [W-1:0] yr, y2;
reg [WS-1:0] s;

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    ff <= 'd0;
    e1 <= 'd0;
    e2 <= 'd0;
    x0 <= 'd0;
    x1 <= 'd0;
    x2 <= 'd0;
    yr <= 'd0;
    y2 <= 'd0;
  end else if (val_ent == 1'b1) begin
    x0 <= x;
    x1 <= x0;
    x2 <= x1;
  end

  v1 <= val_ent;

  // etapa 2: parte no recursiva
  if (v1 == 1'b1) begin
    ff <= {{b0}, {b1}, {b2}} * {{x0}, {x1}, {x2}};
  end

  v2 <= v1;

  // etapa 3: el lazo, redondeo y saturación
  acc = {{ff[WA-FC-2:0]}, ff[WA-FC-1]} - {{a1 * yr}, {a2 * y2}};

  if (re == 1'b1) begin
    acc = acc + {{shift_left(e1[FC-1:0], 1)}, e2};
  end

  case (modo)
    1'b0: begin
      desv = 'd0;
      if (acc[WA-1] == 1'b1) begin
        desv = {shift_left(1, FC), 1'b0};
      end
    end
    1'b1: begin
      desv = {{shift_left(1, FC - 1)}, 1'b0};
    end
  endcase

  suma = acc + desv;
  s = {suma[WA-FC-2:W]};

  fuera = (s[WS-1] != s[WS-1]);

  if (rst == 1'b1) begin
    yr <= 'd0;
    y2 <= 'd0;
    desb <= 1'b0;
  end else if (v2 == 1'b1) begin
    if (fuera && sat == 1'b1) begin
      yr = {{~s[WS-1]}, s[WS-1]};
    end else begin
      yr = {s[W-1:0]};
    end

    y2 <= yr;
    e2 <= e1;
    desb <= 1'b1 when fuera else 1'b0;
  end

  val_sal <= v2;

endmodule

initial begin
  $readmemh("tabla.hex", tabla);
  // ...
end
