// Solución del ejercicio 38.10: CORDIC en modo vectorización. Lleva
// (x, y) al eje x: x_sal = G·√(x² + y²) y z_sal = atan2(y, x).
module cordic_vector #(
  parameter W    = 16,
  parameter ITER = 16,
  parameter G    = 4
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] x_ent,
  input  wire signed [W-1:0] y_ent,
  output reg                 val_sal,
  output reg  signed [W+1:0] x_sal,   // módulo por G ≈ 1,6468
  output reg  signed [W-1:0] z_sal    // fase, ángulo binario
);
  `include "cordic_atan.vh"
  localparam XW = W + 2 + G;
  localparam ZW = W + G;
  function [ZW-1:0] atan_w;
    input integer i;
    reg [32:0] t;
    begin
      t = atan32(i) + (33'd1 << (31 - ZW));
      atan_w = t >> (32 - ZW);
    end
  endfunction

  wire signed [XW-1:0] x [0:ITER];
  wire signed [XW-1:0] y [0:ITER];
  wire signed [ZW-1:0] z [0:ITER];
  wire        [ITER:0] v;

  // prerrotación: si x < 0, gira π y apunta z = π (= -2^(ZW-1))
  wire signed [XW-1:0] xe = {{2{x_ent[W-1]}}, x_ent, {G{1'b0}}};
  wire signed [XW-1:0] ye = {{2{y_ent[W-1]}}, y_ent, {G{1'b0}}};
  wire                 gira = x_ent[W-1];
  reg  signed [XW-1:0] x0, y0;
  reg  signed [ZW-1:0] z0;
  reg                  v0;
  always @(posedge clk) begin
    x0 <= gira ? -xe : xe;
    y0 <= gira ? -ye : ye;
    z0 <= {gira, {(ZW-1){1'b0}}};
    v0 <= rst ? 1'b0 : val_ent;
  end
  assign x[0] = x0;
  assign y[0] = y0;
  assign z[0] = z0;
  assign v[0] = v0;

  // cada etapa gira hacia y = 0: el signo lo decide y, no z
  genvar i;
  generate
    for (i = 0; i < ITER; i = i + 1) begin : etapa
      localparam [ZW-1:0] A = atan_w(i);
      reg signed [XW-1:0] xr, yr;
      reg signed [ZW-1:0] zr;
      reg                 vr;
      always @(posedge clk) begin
        if (y[i][XW-1]) begin            // y < 0: gira antihorario
          xr <= x[i] - (y[i] >>> i);
          yr <= y[i] + (x[i] >>> i);
          zr <= z[i] - A;
        end else begin                   // y ≥ 0: gira horario
          xr <= x[i] + (y[i] >>> i);
          yr <= y[i] - (x[i] >>> i);
          zr <= z[i] + A;
        end
        vr <= rst ? 1'b0 : v[i];
      end
      assign x[i+1] = xr;
      assign y[i+1] = yr;
      assign z[i+1] = zr;
      assign v[i+1] = vr;
    end
  endgenerate

  localparam signed [XW-1:0] MEDIO   = 1 << (G - 1);
  localparam signed [ZW-1:0] MEDIO_Z = 1 << (G - 1);
  always @(posedge clk) begin
    x_sal   <= (x[ITER] + MEDIO) >>> G;
    z_sal   <= (z[ITER] + MEDIO_Z) >>> G;
    val_sal <= rst ? 1'b0 : v[ITER];
  end
endmodule
