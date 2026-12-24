module biquad (
  input clk,
  input rst,
  input val_ent,
  input [W-1:0] x,
  input [C-1:0] b0, b1, b2, a1, a2,
  input modo, re, sat,
  output val_sal,
  output reg [W-1:0] y,
  output desb
);

parameter W = 16;
parameter C = 18;

reg signed [WA-1:0] ff;
reg signed [FC+1:0] e1, e2;
reg v1, v2;
wire val_sal;

always @(posedge clk)
begin
  if (rst == 1) begin
    x0 <= {W{1'b0}};
    x1 <= {W{1'b0}};
    x2 <= {W{1'b0}};
  end else if (val_ent == 1) begin
    x0 <= x;
    x1 <= x0;
    x2 <= x1;
  end

  v1 <= val_ent & ~rst;

  // etapa 2: parte no recursiva
  if (v1 == 1) begin
    ff <= {b0 * x0, b1 * x1, b2 * x2};
  end

  v2 <= v1 & ~rst;

  // etapa 3: el lazo, redondeo y saturación
  reg signed [WA-1:0] acc;
  if (re == 1) begin
    acc = ff - {a1 * yr, a2 * y2};
    acc = acc + shift_left({e1}, 1) - e2;
  end else begin
    acc = ff - {a1 * yr, a2 * y2};
  end

  // Redondear o truncar
  if (modo == 0) begin
    desv = {FC{1'b0}};
  end else begin
    desv = shift_left({W+1{1'b0}}, FC-1);
  end

  suma = acc + desv;
  s = suma[WA+:WS];
  e = signed'{2'b00 & suma[FC+:1]} - desv[FC+:1];

  fuera = (s[WS-1:W] != {WS-W{1'b0}});

  if (rst == 1) begin
    yr <= {W{1'b0}};
    y2 <= {W{1'b0}};
    e1 <= {FC+1{1'b0}};
    e2 <= {FC+1{1'b0}};
    desb <= 1'b0;
  end else if (v2 == 1) begin
    if (fuera && sat == 1) begin
      yr <= (s[WS-1] ? ~s[WS-1] : s);
      yr[W-1] = s[WS-1];
    end else begin
      yr = s;
    end

    y2 = yr;
    e1 = e;
    e2 = e1;
    desb = fuera ? 1'b1 : 1'b0;
  end

  val_sal <= v2 & ~rst;
end

reg signed [W-1:0] x0, x1, x2, yr, y2;

reg signed [WA-1:0] suma; // Agregar una variable para calcular la suma
reg signed [WS-1:0] s;    // Agregar una variable para calcular el valor 's'
reg signed [FC+1:0] e;    // Agregar una variable para calcular el valor 'e'

endmodule
