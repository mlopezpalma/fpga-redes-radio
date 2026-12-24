// Captura del puerto DVP de una cámara OV7670/OV5640 en YUV 4:2:2: separa la
// luminancia Y y la entrega como un flujo de píxeles (val, sof, pix) de 8 bits.
// El reloj es PCLK. Y_IMPAR = 1 si Y va en el segundo byte de cada par (U Y V Y,
// el orden por defecto del OV7670). Latencia: 2 ciclos del byte de Y a pix.
module captura #(
  parameter Y_IMPAR = 1
) (
  input  wire       clk,       // PCLK de la cámara
  input  wire       rst,
  input  wire       vsync,
  input  wire       href,
  input  wire [7:0] d,
  output reg        val,       // pix lleva un píxel nuevo
  output reg        sof,       // primer píxel de la imagen
  output reg  [7:0] pix
);
  reg       vs_r, hr_r;        // registros de entrada (en la E/S de la FPGA)
  reg [7:0] d_r;
  reg       fase;              // 0: primer byte del par; 1: segundo
  reg       nuevo;             // ha pasado VSYNC y aún no ha salido un píxel
  wire      y_ok = hr_r && (fase == Y_IMPAR);
  always @(posedge clk) begin
    vs_r <= vsync;
    hr_r <= href;
    d_r  <= d;
    fase <= hr_r ? ~fase : 1'b0;
    val  <= y_ok;
    sof  <= y_ok && nuevo;
    if (y_ok) pix <= d_r;
    if (vs_r) nuevo <= 1'b1;
    else if (y_ok) nuevo <= 1'b0;
    if (rst) begin
      vs_r <= 1'b0; hr_r <= 1'b0; fase <= 1'b0; nuevo <= 1'b0;
      val <= 1'b0; sof <= 1'b0;
    end
  end
endmodule
