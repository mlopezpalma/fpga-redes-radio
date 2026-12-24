// MAC en coma fija: acumula productos Q1.15 con precisión completa y G bits
// de guarda, y redondea (convergente) y satura una sola vez, al final.
module mac #(
  parameter W  = 16,   // a y b en Q1.(W-1)
  parameter G  = 8,    // bits de guarda: hasta 2^G productos sin desbordar
  parameter FO = 15    // bits fraccionarios de la salida (W bits)
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val,     // hay producto
  input  wire                ult,     // es el último de la suma
  input  wire signed [W-1:0] a,
  input  wire signed [W-1:0] b,
  output reg                 val_sal,
  output reg  signed [W-1:0] y,
  output reg                 desb
);
  localparam WP = 2 * W;             // producto: Q2.(2W-2)
  localparam WA = WP + G;            // acumulador
  localparam K  = 2 * (W - 1) - FO;  // bits que se descartan al final
  localparam WS = WA + 1 - K;
  localparam [WA:0] MEDIO = 1 << (K - 1);

  reg signed [WP-1:0] p;
  reg signed [WA-1:0] acc;
  reg v1, u1, u2, nuevo;
  always @(posedge clk) begin
    p  <= a * b;                     // etapa 1: el producto (un DSP)
    v1 <= rst ? 1'b0 : val;
    u1 <= val & ult;
    u2 <= rst ? 1'b0 : v1 & u1;
    if (rst)
      nuevo <= 1'b1;
    else if (v1) begin               // etapa 2: suma sin redondear
      acc   <= (nuevo ? 0 : acc) + p;
      nuevo <= u1;
    end
  end

  // etapa 3: redondeo convergente y saturación del total
  wire signed [WA:0]   suma = {acc[WA-1], acc} + (MEDIO - 1 + acc[K]);
  wire signed [WS-1:0] s    = suma[WA:K];
  wire fuera = s[WS-1:W-1] != {(WS-W+1){s[WS-1]}};
  always @(posedge clk) begin
    val_sal <= u2;
    if (u2) begin
      desb <= fuera;
      y    <= fuera ? {s[WS-1], {(W-1){~s[WS-1]}}} : s[W-1:0];
    end
  end
endmodule
