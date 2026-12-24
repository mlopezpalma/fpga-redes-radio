// DAC sigma-delta de 1 bit, de orden 1 o 2, sin multiplicadores.
// Orden 1: w1 <= w1 + x - v.  Orden 2: además w2 <= w2 + w1 - 2v.
// v = +2^(W-1) si y = 1, -2^(W-1) si y = 0; y = 1 si el último
// integrador es >= 0. Ruido conformado por (1 - z^-1)^ORDEN.
module sigma_delta #(
  parameter W     = 16,  // bits de la entrada x (con signo)
  parameter ORDEN = 2,   // 1 o 2
  parameter G     = 5    // bits de guarda de los integradores
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] x,     // muestra; se lee en cada ciclo
  output wire                y      // tren de bits hacia la patilla
);
  localparam B = W + G;             // ancho de los integradores
  reg signed [B-1:0] w1 = 0, w2 = 0;

  // el cuantificador es el bit de signo del último integrador
  wire               s  = (ORDEN == 2) ? w2[B-1] : w1[B-1];
  assign y = ~s;

  // realimentación: ±2^(W-1) y ±2^W, constantes elegidas por y
  wire signed [B-1:0] v  = s ? -(1 <<< (W-1)) : (1 <<< (W-1));
  wire signed [B-1:0] v2 = s ? -(1 <<< W)     : (1 <<< W);
  wire signed [B-1:0] xe = {{G{x[W-1]}}, x};     // x extendido

  always @(posedge clk) begin
    if (rst) begin
      w1 <= 0;
      w2 <= 0;
    end else begin
      w1 <= w1 + xe - v;
      if (ORDEN == 2)
        w2 <= w2 + w1 - v2;
    end
  end
endmodule
