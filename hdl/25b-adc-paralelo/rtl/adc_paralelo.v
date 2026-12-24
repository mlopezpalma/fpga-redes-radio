// Interfaz de un ADC paralelo (AD9226: 12 bits, dato tras cada flanco
// de subida de su reloj). Genera adc_clk = clk/DIV, captura el dato en
// el flanco de bajada de adc_clk, lo pasa a complemento a dos, cuenta
// los recortes (OTR) y suma bloques de 2^K muestras (sobremuestreo).
module adc_paralelo #(
  parameter W       = 12,  // bits del ADC
  parameter K       = 4,   // suma de 2^K muestras
  parameter DIV     = 2,   // adc_clk = clk / DIV (par)
  parameter BINARIO = 1    // 1: el ADC da binario natural
) (
  input  wire                  clk,
  input  wire                  rst,
  input  wire [W-1:0]          d_adc,     // patillas de datos
  input  wire                  otr,       // fuera de rango
  output reg                   adc_clk = 0,
  output reg  signed [W-1:0]   muestra = 0,
  output reg                   val = 0,
  output reg  signed [W+K-1:0] suma = 0,
  output reg                   val_suma = 0,
  output reg  [15:0]           recortes = 0
);
  localparam C = (DIV > 2) ? $clog2(DIV) : 1;

  // etapa 0: divisor del reloj del ADC
  reg [C-1:0] cnt = 0;
  always @(posedge clk) begin
    cnt     <= (rst || cnt == DIV - 1) ? 0 : cnt + 1;
    adc_clk <= !rst && (cnt < DIV / 2);
  end

  // etapa 1: captura en el flanco de bajada de adc_clk (registro de E/S)
  (* IOB = "TRUE" *) reg [W-1:0] rd = 0;
  (* IOB = "TRUE" *) reg         ro = 0;
  reg cap = 0;
  always @(posedge clk) begin
    cap <= !rst && adc_clk && (cnt == DIV / 2);
    if (adc_clk && cnt == DIV / 2) begin
      rd <= d_adc;
      ro <= otr;
    end
  end

  // etapa 2: binario natural -> complemento a dos (invertir el MSB)
  always @(posedge clk) begin
    val <= cap;
    if (cap)
      muestra <= BINARIO ? {~rd[W-1], rd[W-2:0]} : rd;
    if (rst)
      recortes <= 0;
    else if (cap && ro && recortes != 16'hFFFF)
      recortes <= recortes + 1;
  end

  // etapa 3: suma de bloques de 2^K muestras, sin redondear
  reg signed [W+K-1:0] acc = 0;
  reg [K-1:0]          n   = 0;
  wire signed [W+K-1:0] me = {{K{muestra[W-1]}}, muestra};
  always @(posedge clk) begin
    val_suma <= 0;
    if (rst) begin
      acc <= 0;
      n   <= 0;
    end else if (val) begin
      n <= n + 1;
      if (n == {K{1'b1}}) begin
        suma     <= acc + me;
        val_suma <= 1;
        acc      <= 0;
      end else
        acc <= acc + me;
    end
  end
endmodule
