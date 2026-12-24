// Sigmoide por 16 tramos lineales (solución 46.9). a en Q4.8 con signo,
// x = a/256 en [-8, 8); y = sigma(x) en unidades de 1/256, saturada a 255.
module sigmoide (
  input  wire               clk,
  input  wire               rst,
  input  wire               val,
  input  wire signed [11:0] a,
  output reg         [7:0]  y,
  output reg                val_sal
);
  reg [16:0] base [0:15];          // c[k] = round(2^16 sigma(k - 8))
  reg [15:0] pend [0:15];          // d[k] = c[k+1] - c[k]
  initial begin
    $readmemh("base.hex", base);
    $readmemh("pendiente.hex", pend);
  end

  // etapa 1: tramo k = (a + 2048) >> 8 y fracción f
  wire [3:0] k = {~a[11], a[10:8]};
  reg  [16:0] c1;
  reg  [15:0] d1;
  reg  [7:0]  f1;
  reg         v1, v2;
  always @(posedge clk) begin
    c1 <= base[k];
    d1 <= pend[k];
    f1 <= a[7:0];
    v1 <= rst ? 1'b0 : val;
  end

  // etapa 2: interpolación v = c + (d*f >> 8), un producto de 16 x 8
  reg [16:0] v;
  wire [23:0] df = d1 * f1;
  always @(posedge clk) begin
    v  <= c1 + df[23:8];
    v2 <= rst ? 1'b0 : v1;
  end

  // etapa 3: redondeo a 8 bits y saturación
  wire [9:0] r = (v + 17'd128) >> 8;
  always @(posedge clk) begin
    y <= (r > 10'd255) ? 8'd255 : r[7:0];
    val_sal <= rst ? 1'b0 : v2;
  end
endmodule
