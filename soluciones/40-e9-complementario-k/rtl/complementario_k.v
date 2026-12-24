// Filtro complementario con K en marcha (solución del ejercicio 9 del cap. 40).
// θ = θ⁻ + redondeo((z − θ⁻)·2^-k), θ⁻ = θ + w − b0; k de 1 a 15.
module complementario_k (
  input  wire               clk,
  input  wire               rst,
  input  wire               val_ent,
  input  wire        [3:0]  k,          // 1 − α = 2^-k
  input  wire signed [15:0] w,          // giróscopo (LSB)
  input  wire signed [15:0] b0,         // sesgo calibrado (LSB)
  input  wire signed [31:0] z,          // ángulo del acelerómetro (pasos)
  output reg                val_sal,
  output wire signed [31:0] theta
);
  reg  signed [47:0] th;
  wire signed [16:0] wc    = w - b0;
  wire signed [47:0] thp   = th + $signed({{15{wc[16]}}, wc, 16'd0});
  wire signed [47:0] e     = $signed({z, 16'd0}) - thp;
  wire signed [47:0] medio = 48'sd1 <<< (k - 1'b1);   // medio LSB de la salida
  wire signed [47:0] cor   = (e + medio) >>> k;       // desplazador de barril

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
