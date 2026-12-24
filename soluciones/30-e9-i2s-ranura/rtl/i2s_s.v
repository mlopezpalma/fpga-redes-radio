// Ejercicio 9: el maestro I2S de 30a con ranuras de S bits. La trama
// tiene 2S periodos de bclk (S = 16: BCK = 32 fs; S = 32: 64 fs).
module i2s_s #(
  parameter W   = 16,                   // bits de muestra (<= S)
  parameter S   = 16,                   // bits por ranura: 16 o 32
  parameter DIV = 4                     // ciclos de clk por medio bclk
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] izq,
  input  wire signed [W-1:0] der,
  output reg                 pide,
  output reg                 bclk,
  output reg                 lrck,
  output reg                 sd_out,
  input  wire                sd_in,
  output reg  signed [W-1:0] izq_rx,
  output reg  signed [W-1:0] der_rx,
  output reg                 val_rx
);
  localparam WD = (DIV > 1) ? $clog2(DIV) : 1;
  localparam WB = $clog2(2*S);          // bits del contador de periodos
  reg  [WD-1:0]  cnt;
  reg  [WB-1:0]  b;
  reg  [2*S-1:0] tx, rx;
  reg            armado;
  wire           tic = (cnt == DIV - 1);
  wire [WB-1:0]  bn  = b + 1'b1;
  wire [S-1:0]   li = {izq, {S{1'b0}}} >> W;
  wire [S-1:0]   ld = {der, {S{1'b0}}} >> W;
  wire [2*S-1:0] rxn = {rx[2*S-2:0], sd_in};

  always @(posedge clk) begin
    pide   <= 1'b0;
    val_rx <= 1'b0;
    if (rst) begin
      cnt <= 0;  bclk <= 1'b0;  b <= {WB{1'b1}};  lrck <= 1'b1;
      sd_out <= 1'b0;  tx <= 0;  armado <= 1'b0;
    end else begin
      cnt <= tic ? 0 : cnt + 1'b1;
      if (tic) begin
        bclk <= ~bclk;
        if (bclk) begin
          b      <= bn;
          lrck   <= bn[WB-1];
          sd_out <= tx[2*S-1];
          tx     <= (bn == 0) ? {li, ld} : {tx[2*S-2:0], 1'b0};
          pide   <= (bn == 0);
        end else begin
          rx <= rxn;
          if (b == 0) begin
            armado <= 1'b1;
            if (armado) begin
              izq_rx <= rxn[2*S-1 -: W];
              der_rx <= rxn[S-1 -: W];
              val_rx <= 1'b1;
            end
          end
        end
      end
    end
  end
endmodule
