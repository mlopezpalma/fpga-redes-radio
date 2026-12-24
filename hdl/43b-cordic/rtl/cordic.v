// CORDIC en modo rotación, segmentado: gira (x, y) el ángulo z.
// Prerrotación de π si |z| ≥ π/2, ITER microrrotaciones de atan(2^-i)
// y redondeo final. Crece por G = 1/K ≈ 1,6468: la entrada ya va por K.
module cordic #(
  parameter W    = 16,  // bits de x, y (con signo) y de z (2^W = una vuelta)
  parameter ITER = 16,  // microrrotaciones (etapas)
  parameter G    = 4    // bits de guarda internos (G ≥ 1)
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,   // hay muestra en la entrada
  input  wire signed [W-1:0] x_ent,
  input  wire signed [W-1:0] y_ent,
  input  wire        [W-1:0] z_ent,     // ángulo binario
  output reg                 val_sal,   // hay muestra en la salida
  output reg  signed [W+1:0] x_sal,
  output reg  signed [W+1:0] y_sal,
  output reg  signed [W-1:0] z_sal      // ángulo que queda por girar
);
  `include "cordic_atan.vh"
  localparam XW = W + 2 + G;   // x, y: 2 bits de crecimiento y G de guarda
  localparam ZW = W + G;       // z con G bits de guarda
  // atan(2^-i) redondeada a ZW bits
  function [ZW-1:0] atan_w;
    input integer i;
    reg [32:0] t;
    begin
      t = atan32(i) + (33'd1 << (31 - ZW));
      atan_w = t >> (32 - ZW);
    end
  endfunction

  // registros de cada etapa: el índice 0 es la salida de la prerrotación
  wire signed [XW-1:0] x [0:ITER];
  wire signed [XW-1:0] y [0:ITER];
  wire signed [ZW-1:0] z [0:ITER];
  wire        [ITER:0] v;

  // etapa de prerrotación: si los dos bits altos de z difieren, |z| ≥ π/2
  wire signed [XW-1:0] xe = {{2{x_ent[W-1]}}, x_ent, {G{1'b0}}};
  wire signed [XW-1:0] ye = {{2{y_ent[W-1]}}, y_ent, {G{1'b0}}};
  wire                 gira = z_ent[W-1] ^ z_ent[W-2];
  reg  signed [XW-1:0] x0, y0;
  reg  signed [ZW-1:0] z0;
  reg                  v0;
  always @(posedge clk) begin
    x0 <= gira ? -xe : xe;
    y0 <= gira ? -ye : ye;
    z0 <= {z_ent[W-1] ^ gira, z_ent[W-2:0], {G{1'b0}}};   // z ± π
    v0 <= rst ? 1'b0 : val_ent;
  end
  assign x[0] = x0;
  assign y[0] = y0;
  assign z[0] = z0;
  assign v[0] = v0;

  // microrrotaciones: dos sumas con desplazamiento y una suma de ángulo
  genvar i;
  generate
    for (i = 0; i < ITER; i = i + 1) begin : etapa
      localparam [ZW-1:0] A = atan_w(i);
      reg signed [XW-1:0] xr, yr;
      reg signed [ZW-1:0] zr;
      reg                 vr;
      always @(posedge clk) begin
        if (z[i][ZW-1]) begin            // z < 0: gira en sentido horario
          xr <= x[i] + (y[i] >>> i);
          yr <= y[i] - (x[i] >>> i);
          zr <= z[i] + A;
        end else begin                   // z ≥ 0: sentido antihorario
          xr <= x[i] - (y[i] >>> i);
          yr <= y[i] + (x[i] >>> i);
          zr <= z[i] - A;
        end
        vr <= rst ? 1'b0 : v[i];
      end
      assign x[i+1] = xr;
      assign y[i+1] = yr;
      assign z[i+1] = zr;
      assign v[i+1] = vr;
    end
  endgenerate

  // salida: quita los bits de guarda redondeando al más próximo
  localparam signed [XW-1:0] MEDIO   = 1 << (G - 1);
  localparam signed [ZW-1:0] MEDIO_Z = 1 << (G - 1);
  always @(posedge clk) begin
    x_sal   <= (x[ITER] + MEDIO) >>> G;
    y_sal   <= (y[ITER] + MEDIO) >>> G;
    z_sal   <= (z[ITER] + MEDIO_Z) >>> G;
    val_sal <= rst ? 1'b0 : v[ITER];
  end
endmodule
