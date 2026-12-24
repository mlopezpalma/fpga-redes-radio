// Conmutación en seis pasos de un BLDC con tres sensores Hall.
// Cada código Hall elige la fase que va a +V_dc (troceada por pwm) y la que
// va a masa. Los códigos 000 y 111 no existen: todo abierto y error.
module seis_pasos (
  input  wire       clk,
  input  wire       rst,
  input  wire [2:0] hall,      // {Ha, Hb, Hc}
  input  wire       sentido,   // 0: par positivo; 1: par negativo
  input  wire       pwm,       // trocea el transistor de arriba
  output reg  [5:0] puertas,   // {ah, al, bh, bl, ch, cl}
  output reg        error
);
  reg [2:0] h1;                // Hall registrado una vez
  reg [5:0] t;                 // fase alta y fase baja de este paso
  always @(*) begin
    case (h1)                  // tabla de la ecuación de las fem
      3'b101: t = 6'b10_01_00;   // a+ b−
      3'b100: t = 6'b10_00_01;   // a+ c−
      3'b110: t = 6'b00_10_01;   // b+ c−
      3'b010: t = 6'b01_10_00;   // b+ a−
      3'b011: t = 6'b01_00_10;   // c+ a−
      3'b001: t = 6'b00_01_10;   // c+ b−
      default: t = 6'b00_00_00;
    endcase
    if (sentido)               // par negativo: se intercambian + y −
      t = {t[4], t[5], t[2], t[3], t[0], t[1]};
  end
  always @(posedge clk) begin
    if (rst) begin
      h1      <= 3'b000;
      puertas <= 6'b0;
      error   <= 1'b0;
    end else begin
      h1      <= hall;
      puertas <= t & {pwm, 1'b1, pwm, 1'b1, pwm, 1'b1};
      error   <= (h1 == 3'b000) || (h1 == 3'b111);
    end
  end
endmodule
