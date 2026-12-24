// Polinomio de grado 4 por Horner en coma fija Q1.15:
//   y = (((c4*x + c3)*x + c2)*x + c1)*x + c0
// El mismo cálculo con ETAPAS segmentos de lógica entre registros (1, 2 o 4):
// 0, 1 o 3 registros intermedios. Cada paso es un producto (un DSP) y una suma.
// Los coeficientes son de configuración: se cambian rara vez y no viajan por
// la segmentación. Latencia: ETAPAS + 1 ciclos de val_ent a val_sal.
module horner #(
  parameter W = 16,      // bits de x, de los coeficientes y de y (con signo)
  parameter F = 15,      // bits fraccionarios
  parameter ETAPAS = 4   // segmentos de lógica: 1, 2 o 4
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] x,
  input  wire signed [W-1:0] c0, c1, c2, c3, c4,
  output wire                val_sal,
  output wire signed [W-1:0] y
);
  localparam PASO = 4 / ETAPAS;   // pasos de Horner en cada segmento

  // registros de entrada: todos los caminos empiezan en un biestable
  reg signed [W-1:0] xr, k0, k1, k2, k3, k4;
  reg                vr;
  always @(posedge clk) begin
    xr <= x;
    k0 <= c0; k1 <= c1; k2 <= c2; k3 <= c3; k4 <= c4;
    vr <= rst ? 1'b0 : val_ent;
  end

  // buses con el acumulado, x y la validez a la entrada de cada paso
  wire [5*W-1:0] a_bus, x_bus;
  wire [4:0]     v_bus;
  wire [4*W-1:0] k_bus = {k0, k1, k2, k3};   // el paso i suma k_bus[i]
  assign a_bus[W-1:0] = k4;
  assign x_bus[W-1:0] = xr;
  assign v_bus[0]     = vr;

  genvar i;
  generate
    for (i = 0; i < 4; i = i + 1) begin : paso
      wire signed [W-1:0]   a  = a_bus[i*W +: W];    // un trozo de bus no
      wire signed [W-1:0]   xi = x_bus[i*W +: W];    // tiene signo: se declara
      wire signed [W-1:0]   ki = k_bus[i*W +: W];
      wire signed [2*W-1:0] p  = a * xi;             // producto: un DSP
      wire signed [W-1:0]   s  = p[F+W-1:F] + ki;    // trunca F bits y suma
      if ((i + 1) % PASO == 0) begin : con_registro
        reg signed [W-1:0] ar, xq;
        reg                vq;
        always @(posedge clk) begin
          ar <= s;
          xq <= xi;
          vq <= rst ? 1'b0 : v_bus[i];
        end
        assign a_bus[(i+1)*W +: W] = ar;
        assign x_bus[(i+1)*W +: W] = xq;
        assign v_bus[i+1]          = vq;
      end else begin : sin_registro
        assign a_bus[(i+1)*W +: W] = s;
        assign x_bus[(i+1)*W +: W] = xi;
        assign v_bus[i+1]          = v_bus[i];
      end
    end
  endgenerate

  assign y       = a_bus[4*W +: W];
  assign val_sal = v_bus[4];
endmodule
