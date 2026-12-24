// Micrófono PDM a PCM (30b): genera el reloj del micrófono, lee un bit
// por periodo y lo pasa por el CIC diezmador de 29a (hdl/29a-cic).
// Con L/R a masa el micrófono da el dato mientras pdm_clk está bajo:
// se toma en el ciclo en que pdm_clk sube. Bit 1 -> +1, bit 0 -> -1.
module pdm_pcm #(
  parameter DIVP = 4,                   // ciclos de clk por medio pdm_clk
  parameter R    = 64,                  // diezmado: f_pcm = f_pdm / R
  parameter N    = 4,                   // etapas del CIC
  parameter WOUT = 16                   // bits de la salida PCM
) (
  input  wire                   clk,
  input  wire                   rst,
  output reg                    pdm_clk,  // al micrófono
  input  wire                   pdm_dat,  // del micrófono
  output wire signed [WOUT-1:0] y,        // muestra PCM
  output wire                   y_val     // un ciclo por muestra
);
  localparam WD = (DIVP > 1) ? $clog2(DIVP) : 1;
  reg [WD-1:0]     cnt;
  reg              d1;                  // registro de entrada
  reg signed [1:0] x;                   // +1 o -1
  reg              x_val;
  wire             tic = (cnt == DIVP - 1);

  always @(posedge clk) begin
    d1    <= pdm_dat;
    x_val <= 1'b0;
    if (rst) begin
      cnt <= 0;  pdm_clk <= 1'b0;
    end else begin
      cnt <= tic ? 0 : cnt + 1'b1;
      if (tic) begin
        pdm_clk <= ~pdm_clk;
        if (!pdm_clk) begin             // sube: fin de la mitad baja
          x     <= d1 ? 2'sb01 : 2'sb11;
          x_val <= 1'b1;
        end
      end
    end
  end

  cic_dec #(.R(R), .N(N), .M(1), .WIN(2), .WOUT(WOUT)) u_cic (
    .clk(clk), .rst(rst), .x(x), .x_val(x_val), .y(y), .y_val(y_val));
endmodule
