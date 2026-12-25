// módulo de la capa de salida con ReLU
module relu(
  input clk,
  input rst_n,
  input [17:0] a1,
  output reg z
);
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      z <= 'bz;
    else
      z <= (a1 >> 5) < 'd16 ? a1 : 'hz;
  end
endmodule

// módulo de la capa de salida con logit
module logit(
  input clk,
  input rst_n,
  input [17:0] z,
  output reg [9:0] clase
);
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      clase <= 'bz;
    else
      clase <= $signed(z[9]) ? $clog2(z) : 'hz;
  end
endmodule

// módulo de la red neuronal con hls4ml
module mlp_hls4ml(
  input clk,
  input rst_n,
  input [319:0] x,
  input x_valido,
  output reg x_listo,
  output reg [10*17-1:0] z,
  output reg z_valido
);
  // entradas y salidas de la red neuronal
  wire signed [5:0] a1;
  wire signed [9:0] clase;
  wire signed [17:0] h;

  // módulo de la capa oculta con ReLU
  relu #(.BZ(17)) relu_module(
    .clk(clk),
    .rst_n(rst_n),
    .a1(a1),
    .z(h)
  );

  // módulo de la capa de salida con logit
  logit #(.BZ(17)) logit_module(
    .clk(clk),
    .rst_n(rst_n),
    .z(z),
    .clase(clase)
  );

  // procesamiento de las entradas y salidas
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      x_listo <= 'bz;
      z_valido <= 'bz;
    end else begin
      // procesar las entradas
      a1 <= (x >> {6{1'b0}}) << 5;

      // procesar la salida de la capa oculta con ReLU
      h <= relu_module.h;

      // procesar la salida de la capa de salida con logit
      z[10*17-1:0] <= (logit_module.clase << {9{1'b0}});

      // actualizar las señales de listo y válido
      x_listo <= 1'b1;
      z_valido <= 1'b1;
    end
  end

endmodule
