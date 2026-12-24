// Biquad en forma directa II transpuesta, con los estados s1 y s2 de
// precisión completa: da exactamente las mismas muestras que 27a (DF-I).
//   y[n]  = Q(b0 x[n] + s1)
//   s1   <= b1 x[n] - a1 y[n] + s2
//   s2   <= b2 x[n] - a2 y[n]
module biquad_df2t #(
  parameter W = 16,
  parameter C = 18
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] x,
  input  wire signed [C-1:0] b0, b1, b2, a1, a2,
  input  wire                modo,      // 0 redondea, 1 trunca hacia 0
  input  wire                sat,       // 1 satura, 0 da la vuelta
  output reg                 val_sal,
  output reg  signed [W-1:0] y,
  output reg                 desb
);
  localparam FC = C - 2;
  localparam WA = W + C + 3;
  localparam WS = WA + 1 - FC;
  localparam signed [W-1:0] MAXI = {1'b0, {(W-1){1'b1}}};
  localparam signed [W-1:0] MINI = {1'b1, {(W-1){1'b0}}};

  // etapa 1: registro de entrada
  reg signed [W-1:0] xr;
  reg v1;
  always @(posedge clk) begin
    if (val_ent) xr <= x;
    v1 <= rst ? 1'b0 : val_ent;
  end

  // etapa 2: salida y estados, todo en el lazo
  reg  signed [WA-1:0] s1, s2;
  wire signed [WA-1:0] acc = b0 * xr + s1;
  wire [WA:0] desv = modo ? (acc[WA-1] ? (1 << FC) - 1 : 0)
                          : 1 << (FC - 1);
  wire signed [WA:0]   suma = {acc[WA-1], acc} + desv;
  wire signed [WS-1:0] s    = suma[WA:FC];
  wire fuera = s[WS-1:W-1] != {(WS-W+1){s[WS-1]}};
  wire signed [W-1:0]  yn = (fuera && sat) ? (s[WS-1] ? MINI : MAXI)
                                           : s[W-1:0];
  always @(posedge clk) begin
    if (rst) begin
      s1 <= 0;  s2 <= 0;  y <= 0;  desb <= 1'b0;
    end else if (v1) begin
      y    <= yn;
      desb <= fuera;
      s1   <= b1 * xr - a1 * yn + s2;
      s2   <= b2 * xr - a2 * yn;
    end
    val_sal <= rst ? 1'b0 : v1;
  end
endmodule
