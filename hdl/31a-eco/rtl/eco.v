// Eco con realimentación (31a): una línea de retardo circular en BRAM.
//   y[n] = sat( x[n] + g·y[n-d] ),  g en Q1.(W-1), redondeo al más cercano
// Admite una muestra cada 3 ciclos de clk como mucho (val_ent). La memoria
// no se borra con rst: empieza a cero y guarda lo último que se escribió.
module eco #(
  parameter W  = 16,                    // bits de x, y y g
  parameter AW = 12                     // retardo máximo: 2^AW - 1 muestras
) (
  input  wire                 clk,
  input  wire                 rst,      // borra el puntero y la validez
  input  wire                 val_ent,  // hay muestra a la entrada
  input  wire signed [W-1:0]  x,
  input  wire        [AW-1:0] d,        // retardo en muestras (1 o más)
  input  wire signed [W-1:0]  g,        // realimentación, Q1.(W-1)
  output reg                  val_sal,
  output reg  signed [W-1:0]  y
);
  localparam signed [W+1:0]   MAXI  = (1 <<< (W-1)) - 1;
  localparam signed [W+1:0]   MINI  = -(1 <<< (W-1));
  localparam signed [2*W-1:0] MEDIO = 1 <<< (W-2);   // medio LSB de salida

  reg  signed [W-1:0]   mem [0:(1<<AW)-1];   // la línea de retardo
  reg         [AW-1:0]  wp;                  // dónde se escribe y[n]
  reg  signed [W-1:0]   q, xr;               // y[n-d] leído y x[n]
  reg  signed [2*W-1:0] p;                   // g·y[n-d]: un DSP
  reg                   v1, v2;
  wire        [AW-1:0]  ra = wp - d;         // dirección de y[n-d], módulo 2^AW
  integer i, j;                              // memoria a cero, en dos bucles
  initial for (i = 0; i < (1 << (AW/2)); i = i + 1)       // (yosys no
    for (j = 0; j < (1 << (AW - AW/2)); j = j + 1)      // desenrolla
      mem[(i << (AW - AW/2)) + j] = 0;                  // más de 4000)

  // redondeo al más cercano, suma y saturación (combinacional)
  wire signed [2*W-1:0] pr = (p + MEDIO) >>> (W-1);
  wire signed [W+1:0]   s  = xr + $signed(pr[W+1:0]);
  wire signed [W-1:0]   ys = (s > MAXI) ? MAXI[W-1:0] :
                             (s < MINI) ? MINI[W-1:0] : s[W-1:0];

  // la BRAM: lee y[n-d] al llegar la muestra; escribe y[n] dos ciclos después
  always @(posedge clk) begin
    if (val_ent) q <= mem[ra];
    if (v2)      mem[wp] <= ys;
  end

  always @(posedge clk) begin
    if (val_ent) xr <= x;
    p <= q * g;                                // etapa 1: el producto
    if (rst) begin
      v1 <= 1'b0;  v2 <= 1'b0;  val_sal <= 1'b0;  wp <= 0;
    end else begin
      v1 <= val_ent;  v2 <= v1;  val_sal <= v2;
      if (v2) begin                            // etapa 2: y[n] sale
        y  <= ys;
        wp <= wp + 1'b1;
      end
    end
  end
endmodule
