// Discriminador de FM por arcotangente: fase con el CORDIC de 43-e10,
// diferencia de fases (frecuencia instantánea) y deénfasis de un polo.
module fm_discriminador #(
  parameter W    = 16,     // bits de I, Q, fase y audio
  parameter F    = 8,      // bits fraccionarios del deénfasis
  parameter ALFA = 5240    // 1 - exp(-1/(fs·tau)) en Q0.16
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] i_ent,
  input  wire signed [W-1:0] q_ent,
  output reg                 val_sal,
  output reg  signed [W-1:0] frec,     // 2^W = fs
  output reg  signed [W-1:0] audio,    // frec tras el deénfasis
  output reg  signed [W+1:0] modulo    // |IQ| por la ganancia del CORDIC
);
  // fase y módulo de cada muestra (latencia ITER + 2)
  wire                vc;
  wire signed [W+1:0] xc;
  wire signed [W-1:0] zc;
  cordic_vector #(.W(W), .ITER(16), .G(4)) u_cordic (
    .clk(clk), .rst(rst), .val_ent(val_ent), .x_ent(i_ent), .y_ent(q_ent),
    .val_sal(vc), .x_sal(xc), .z_sal(zc));

  // etapa A: d = z[n] - z[n-1]; el desbordamiento de W bits es el mod 2π
  reg signed [W-1:0] zprev, d;
  reg signed [W+1:0] ma;
  reg                va;
  always @(posedge clk) begin
    if (rst)
      zprev <= 0;
    else if (vc) begin
      zprev <= zc;
      d     <= zc - zprev;
      ma    <= xc;
    end
    va <= rst ? 1'b0 : vc;
  end

  // etapa B: deénfasis acc += α·(d·2^F - acc), en un solo ciclo (bucle)
  localparam AW = W + F;
  reg  signed [AW-1:0]   acc;
  wire signed [AW:0]     e = $signed({d, {F{1'b0}}}) - acc;
  wire signed [16:0]     a = ALFA;
  wire signed [AW+17:0]  p = e * a + (1 <<< 15);
  reg  signed [W-1:0]    db;
  reg  signed [W+1:0]    mb;
  reg                    vb;
  always @(posedge clk) begin
    if (rst)
      acc <= 0;
    else if (va) begin
      acc <= acc + (p >>> 16);
      db  <= d;
      mb  <= ma;
    end
    vb <= rst ? 1'b0 : va;
  end

  // etapa C: redondeo del audio y salida
  localparam signed [AW-1:0] MEDIO = 1 <<< (F - 1);
  wire signed [AW-1:0] ar = (acc + MEDIO) >>> F;
  always @(posedge clk) begin
    audio   <= ar[W-1:0];
    frec    <= db;
    modulo  <= mb;
    val_sal <= rst ? 1'b0 : vb;
  end
endmodule
