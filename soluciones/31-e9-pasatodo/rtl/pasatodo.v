// Pasa todo de Schroeder (ejercicio 26.9), a partir del eco de 31a:
//   v[n] = sat(x[n] + g·v[n-d]),   y[n] = sat(v[n-d] - g·v[n])
//   H(z) = (-g + z^-d) / (1 - g·z^-d): |H| = 1 a toda frecuencia
// La línea guarda v. Una muestra cada 5 ciclos como mucho.
module pasatodo #(
  parameter W  = 16,
  parameter AW = 12
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 val_ent,
  input  wire signed [W-1:0]  x,
  input  wire        [AW-1:0] d,        // retardo, 1 o más
  input  wire signed [W-1:0]  g,        // Q1.(W-1)
  output reg                  val_sal,
  output reg  signed [W-1:0]  y
);
  localparam signed [W+1:0]   MAXI  = (1 <<< (W-1)) - 1;
  localparam signed [W+1:0]   MINI  = -(1 <<< (W-1));
  localparam signed [2*W-1:0] MEDIO = 1 <<< (W-2);
  reg  signed [W-1:0]   mem [0:(1<<AW)-1];
  reg         [AW-1:0]  wp;
  reg  signed [W-1:0]   q, xr, vr;
  reg  signed [2*W-1:0] p;
  reg                   v1, v2, v3, v4;
  wire        [AW-1:0]  ra = wp - d;
  integer i, j;
  initial for (i = 0; i < (1 << (AW/2)); i = i + 1)
    for (j = 0; j < (1 << (AW - AW/2)); j = j + 1)
      mem[(i << (AW - AW/2)) + j] = 0;

  // redondeo de p y la suma o resta con saturación (se usa dos veces)
  wire signed [2*W-1:0] pr = (p + MEDIO) >>> (W-1);
  wire signed [W+1:0]   sv = xr + $signed(pr[W+1:0]);   // etapa 2
  wire signed [W+1:0]   sy = q  - $signed(pr[W+1:0]);   // etapa 4
  wire signed [W-1:0]   vs = (sv > MAXI) ? MAXI[W-1:0] :
                             (sv < MINI) ? MINI[W-1:0] : sv[W-1:0];
  wire signed [W-1:0]   ysat = (sy > MAXI) ? MAXI[W-1:0] :
                               (sy < MINI) ? MINI[W-1:0] : sy[W-1:0];

  always @(posedge clk) begin
    if (val_ent) q <= mem[ra];               // v[n-d]
    if (v2)      mem[wp] <= vs;              // v[n]
  end

  always @(posedge clk) begin
    if (val_ent) xr <= x;
    if (v2)      vr <= vs;
    p <= v3 ? vr * g : q * g;                // un solo producto, dos usos
    if (rst) begin
      {v1, v2, v3, v4} <= 4'b0;  val_sal <= 1'b0;  wp <= 0;
    end else begin
      {v1, v2, v3, v4} <= {val_ent, v1, v2, v3};
      val_sal <= v4;
      if (v2) wp <= wp + 1'b1;
      if (v4) y  <= ysat;
    end
  end
endmodule
