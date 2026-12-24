// Filtro complementario (40a): θ = θ⁻ + (z − θ⁻)·2^-K, con θ⁻ = θ + w − b0.
// Ángulo en «pasos» (1 LSB del giróscopo durante una muestra), 16 bits
// fraccionarios en 48 bits. Sin multiplicadores: dos sumas y un desplazamiento.
module complementario #(
  parameter K = 8                       // 1 − α = 2^-K
) (
  input  wire               clk,
  input  wire               rst,
  input  wire               val_ent,    // hay muestra
  input  wire signed [15:0] w,          // giróscopo (LSB)
  input  wire signed [15:0] b0,         // sesgo calibrado del giróscopo (LSB)
  input  wire signed [31:0] z,          // ángulo del acelerómetro (pasos)
  output reg                val_sal,
  output wire signed [31:0] theta       // ángulo (pasos)
);
  localparam FS = 16;
  reg  signed [47:0] th;                               // θ con 16 fraccionarios
  wire signed [16:0] wc  = w - b0;                     // giro corregido
  wire signed [47:0] thp = th + $signed({{15{wc[16]}}, wc, 16'd0});
  wire signed [47:0] e   = $signed({z, 16'd0}) - thp;  // error de inclinación
  wire signed [47:0] cor = (e + (48'sd1 <<< (K - 1))) >>> K;   // redondeo

  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (rst) begin
      th <= 0;
    end else if (val_ent) begin
      th      <= thp + cor;
      val_sal <= 1'b1;
    end
  end
  assign theta = th[47:16];
endmodule
