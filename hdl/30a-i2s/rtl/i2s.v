// Maestro I2S (30a): genera bclk y lrck, envía izq/der por sd_out y
// recibe sd_in. Trama de 64 periodos de bclk: dos ranuras de 32 bits,
// MSB primero, un periodo de bclk después del cambio de lrck (I2S).
// Los datos cambian en el flanco de bajada de bclk y se leen en el de
// subida. Todo va con clk: bclk es un registro, no un reloj.
module i2s #(
  parameter W   = 24,                   // bits de muestra (<= 32)
  parameter DIV = 4                     // ciclos de clk por medio bclk
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] izq,       // muestras que se envían
  input  wire signed [W-1:0] der,
  output reg                 pide,      // las ha tomado: pon las siguientes
  output reg                 bclk,
  output reg                 lrck,      // 0 izquierdo, 1 derecho
  output reg                 sd_out,
  input  wire                sd_in,
  output reg  signed [W-1:0] izq_rx,    // muestras recibidas
  output reg  signed [W-1:0] der_rx,
  output reg                 val_rx     // un ciclo: trama recibida
);
  localparam WD = (DIV > 1) ? $clog2(DIV) : 1;
  reg  [WD-1:0] cnt;                    // divisor de clk
  reg  [5:0]    b;                      // periodo de bclk en la trama
  reg  [63:0]   tx, rx;                 // registros de desplazamiento
  reg           armado;                 // ya hay una trama entera
  wire          tic = (cnt == DIV - 1);
  wire [5:0]    bn  = b + 1'b1;         // periodo que empieza al bajar
  wire [31:0]   li = {izq, 32'd0} >> W;  // muestra arriba en su ranura
  wire [31:0]   ld = {der, 32'd0} >> W;
  wire [63:0]   carga = {li, ld};
  wire [63:0]   rxn = {rx[62:0], sd_in};

  always @(posedge clk) begin
    pide   <= 1'b0;
    val_rx <= 1'b0;
    if (rst) begin
      cnt <= 0;  bclk <= 1'b0;  b <= 6'd63;  lrck <= 1'b1;
      sd_out <= 1'b0;  tx <= 0;  armado <= 1'b0;
    end else begin
      cnt <= tic ? 0 : cnt + 1'b1;
      if (tic) begin
        bclk <= ~bclk;
        if (bclk) begin                 // flanco de bajada: emite
          b      <= bn;
          lrck   <= bn[5];
          sd_out <= tx[63];
          tx     <= (bn == 0) ? carga : {tx[62:0], 1'b0};
          pide   <= (bn == 0);
        end else begin                  // flanco de subida: lee
          rx <= rxn;
          if (b == 0) begin             // llegó el bit 63 de la trama
            armado <= 1'b1;
            if (armado) begin
              izq_rx <= rxn[63 -: W];
              der_rx <= rxn[31 -: W];
              val_rx <= 1'b1;
            end
          end
        end
      end
    end
  end
endmodule
