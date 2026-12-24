// Detector de envolvente AM sobre IQ: max(|I|,|Q|) + min(|I|,|Q|)·2^-BS
// y un bloqueador de continua de un polo que deja solo el audio.
module am_envolvente #(
  parameter W  = 16,   // bits de I y Q
  parameter K  = 10,   // polo del bloqueador: p = 1 - 2^-K
  parameter F  = 8,    // bits fraccionarios del bloqueador
  parameter BS = 1     // beta = 2^-BS
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] i_ent,
  input  wire signed [W-1:0] q_ent,
  output reg                 val_sal,
  output reg         [W:0]   env_sal,   // envolvente, sin signo
  output reg  signed [W+2:0] audio      // envolvente sin continua
);
  localparam VW = W + 3 + F;            // acumulador del bloqueador

  // etapa 1: valores absolutos (W+1 bits: |-2^(W-1)| cabe)
  wire signed [W:0] ie = i_ent, qe = q_ent;
  reg  [W:0] ai, aq;
  reg        v1;
  always @(posedge clk) begin
    ai <= ie[W] ? -ie : ie;
    aq <= qe[W] ? -qe : qe;
    v1 <= rst ? 1'b0 : val_ent;
  end

  // etapa 2: máximo más mínimo desplazado
  wire       mayor = ai >= aq;
  wire [W:0] mx = mayor ? ai : aq;
  wire [W:0] mn = mayor ? aq : ai;
  reg  [W:0] e;
  reg        v2;
  always @(posedge clk) begin
    e  <= mx + (mn >> BS);
    v2 <= rst ? 1'b0 : v1;
  end

  // etapa 3: bloqueador de continua, v += (e - e1)·2^F - v·2^-K
  reg  signed [VW-1:0] v;
  reg         [W:0]    e1;
  wire signed [W+1:0]  dif = $signed({1'b0, e}) - $signed({1'b0, e1});
  reg                  v3;
  always @(posedge clk) begin
    if (rst) begin
      v  <= 0;
      e1 <= 0;
    end else if (v2) begin
      v  <= v - (v >>> K) + (dif <<< F);
      e1 <= e;
    end
    v3 <= rst ? 1'b0 : v2;
  end

  // etapa 4: redondeo y salida
  localparam signed [VW-1:0] MEDIO = 1 <<< (F - 1);
  wire signed [VW-1:0] vr = (v + MEDIO) >>> F;
  always @(posedge clk) begin
    audio   <= vr[W+2:0];
    env_sal <= e1;
    val_sal <= rst ? 1'b0 : v3;
  end
endmodule
