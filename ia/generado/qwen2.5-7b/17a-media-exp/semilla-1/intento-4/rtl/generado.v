module media_exp #(
  parameter W = 16,
  parameter K = 4,
  parameter G = 4
) (
  input  logic clk,
  input  logic rst,
  input  logic x_val,
  input  logic [W-1:0] x,
  output logic [W-1:0] y,
  output logic        y_val
);
  localparam W_G = W + G;
  logic signed [W_G-1:0] acc;

  always_ff @(posedge clk, posedge rst) begin
    if (rst) begin
      acc <= '0;
      y_val <= 0;
    end else if (x_val) begin
      logic signed [W_G+1:0] diff;
      diff = {x, 1'b0} << G - acc;
      acc <= acc + (diff >> K);
    end
  end

  always_ff @(posedge clk) begin
    y <= (acc + (1 << (G-1))) >> G;
    y_val <= x_val;
  end
endmodule

// Testbench
module tb_media_exp;
  parameter W = 16;
  parameter K = 4;
  parameter G = 4;

  logic clk, rst;
  logic x_val;
  logic [W-1:0] x;
  logic [W-1:0] y;
  logic        y_val;

  // Instancia el módulo media_exp
  media_exp #(.W(W), .K(K), .G(G)) uut (
    .clk(clk),
    .rst(rst),
    .x_val(x_val),
    .x(x),
    .y(y),
    .y_val(y_val)
  );

  // Genera la señal de reloj
  always #5 clk = ~clk;

  initial begin
    // Inicializa las señales
    rst = 1;
    x_val = 0;
    x = 0;
    #20; // Espera un ciclo para asegurar que el reset se active

    // Lanza los tests
    $display("Arrancando pruebas...");
    `include "tb/test_media_exp.py"
  end
endmodule
