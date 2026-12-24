// Ejercicio 10 del capítulo 3: el horner de 03a con un registro más en cada
// paso, entre el producto y la suma (8 segmentos, latencia 9). El registro
// del producto es el que el DSP lleva dentro (MREG en AMD, el de salida en
// las demás familias): la síntesis puede absorberlo.
module horner8 #(
  parameter W = 16,
  parameter F = 15,
  parameter ETAPAS = 8   // fijo: lo lee el banco para saber la latencia
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] x,
  input  wire signed [W-1:0] c0, c1, c2, c3, c4,
  output wire                val_sal,
  output wire signed [W-1:0] y
);
  reg signed [W-1:0] xr, k0, k1, k2, k3, k4;
  reg                vr;
  always @(posedge clk) begin
    xr <= x;
    k0 <= c0; k1 <= c1; k2 <= c2; k3 <= c3; k4 <= c4;
    vr <= rst ? 1'b0 : val_ent;
  end

  wire [5*W-1:0] a_bus, x_bus;
  wire [4:0]     v_bus;
  wire [4*W-1:0] k_bus = {k0, k1, k2, k3};
  assign a_bus[W-1:0] = k4;
  assign x_bus[W-1:0] = xr;
  assign v_bus[0]     = vr;

  genvar i;
  generate
    for (i = 0; i < 4; i = i + 1) begin : paso
      wire signed [W-1:0] a  = a_bus[i*W +: W];
      wire signed [W-1:0] xi = x_bus[i*W +: W];
      wire signed [W-1:0] ki = k_bus[i*W +: W];
      reg  signed [2*W-1:0] pr;            // segmento 1: el producto
      reg  signed [W-1:0]   xm, ar, xq;
      reg                   vm, vq;
      always @(posedge clk) begin
        pr <= a * xi;
        xm <= xi;
        vm <= rst ? 1'b0 : v_bus[i];
        ar <= pr[F+W-1:F] + ki;           // segmento 2: trunca y suma
        xq <= xm;
        vq <= rst ? 1'b0 : vm;
      end
      assign a_bus[(i+1)*W +: W] = ar;
      assign x_bus[(i+1)*W +: W] = xq;
      assign v_bus[i+1]          = vq;
    end
  endgenerate

  assign y       = a_bus[4*W +: W];
  assign val_sal = v_bus[4];
endmodule
