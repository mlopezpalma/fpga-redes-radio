// Biquad en forma directa I y coma fija:
//   y[n] = b0 x[n] + b1 x[n-1] + b2 x[n-2] - a1 y[n-1] - a2 y[n-2]
// x e y con signo en Q1.(W-1); coeficientes en Q2.(C-2), de -2 a 2.
// La suma es exacta (acumulador ancho) y solo se redondea una vez, al
// final: modo 0 al más cercano, 1 truncando hacia cero (magnitud).
// re 1 suma 2e[n-1] - e[n-2], el error de redondeo de las dos muestras
// anteriores: el ruido sale filtrado por (1 - z^-1)^2.
// sat 1 satura; sat 0 da la vuelta (para ver las oscilaciones).
module biquad #(
  parameter W = 16,                     // bits de x e y
  parameter C = 18                      // bits de los coeficientes
) (
  input  wire                clk,
  input  wire                rst,       // borra los estados y la validez
  input  wire                val_ent,   // hay muestra a la entrada
  input  wire signed [W-1:0] x,
  input  wire signed [C-1:0] b0, b1, b2, a1, a2,
  input  wire                modo,      // 0 redondea, 1 trunca hacia 0
  input  wire                re,        // realimentación del error
  input  wire                sat,       // 1 satura, 0 da la vuelta
  output reg                 val_sal,
  output reg  signed [W-1:0] y,         // y[n], que es también y[n-1]
  output reg                 desb       // y no cabía en W bits
);
  localparam FC = C - 2;                // bits fraccionarios de los coef.
  localparam WA = W + C + 3;            // cinco productos sin desbordar
  localparam WS = WA + 1 - FC;          // bits que quedan tras redondear
  localparam signed [W-1:0] MAXI = {1'b0, {(W-1){1'b1}}};
  localparam signed [W-1:0] MINI = {1'b1, {(W-1){1'b0}}};

  // etapa 1: línea de retardo de la entrada x[n], x[n-1], x[n-2]
  reg signed [W-1:0] x0, x1, x2;
  reg v1, v2;
  always @(posedge clk) begin
    if (rst) begin
      x0 <= 0;  x1 <= 0;  x2 <= 0;
    end else if (val_ent) begin
      x0 <= x;  x1 <= x0;  x2 <= x1;
    end
    v1 <= rst ? 1'b0 : val_ent;
  end

  // etapa 2: parte no recursiva (tres productos), fuera del lazo
  reg signed [WA-1:0] ff;
  always @(posedge clk) begin
    if (v1)
      ff <= b0 * x0 + b1 * x1 + b2 * x2;
    v2 <= rst ? 1'b0 : v1;
  end

  // etapa 3: el lazo. y[n-1] = y; y[n-2] = y2; e1, e2 errores anteriores
  reg  signed [W-1:0]  y2;
  reg  signed [FC+1:0] e1, e2;
  wire signed [WA-1:0] ef  = re ? 2 * e1 - e2 : 0;
  wire signed [WA-1:0] acc = ff - a1 * y - a2 * y2 + ef;
  wire [WA:0] desv = modo ? (acc[WA-1] ? (1 << FC) - 1 : 0)
                          : 1 << (FC - 1);
  wire signed [WA:0]   suma = {acc[WA-1], acc} + desv;
  wire signed [WS-1:0] s    = suma[WA:FC];
  // error: lo que se ha quitado, acc - s·2^FC = (bits bajos) - desv
  wire signed [FC+1:0] e    = $signed({2'b00, suma[FC-1:0]})
                            - $signed(desv[FC+1:0]);
  wire fuera = s[WS-1:W-1] != {(WS-W+1){s[WS-1]}};
  always @(posedge clk) begin
    if (rst) begin
      y <= 0;  y2 <= 0;  e1 <= 0;  e2 <= 0;  desb <= 1'b0;
    end else if (v2) begin
      y    <= (fuera && sat) ? (s[WS-1] ? MINI : MAXI) : s[W-1:0];
      y2   <= y;
      e1   <= e;
      e2   <= e1;
      desb <= fuera;
    end
    val_sal <= rst ? 1'b0 : v2;
  end
endmodule
