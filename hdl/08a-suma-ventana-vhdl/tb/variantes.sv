// Los mismos envoltorios para Icarus: las variantes de 07a por nombre.
module suma_ventana_cadena #(parameter int W = 10, N = 5, ARQ = 0) (
  input logic clk, rst, ent_val, input logic signed [W-1:0] x,
  output logic sal_val, output logic signed [W+$clog2(N)-1:0] y);
  suma_ventana #(.W(W), .N(N), .ARQ(ARQ)) u (.*);
endmodule

module suma_ventana_arbol #(parameter int W = 8, N = 13, ARQ = 1) (
  input logic clk, rst, ent_val, input logic signed [W-1:0] x,
  output logic sal_val, output logic signed [W+$clog2(N)-1:0] y);
  suma_ventana #(.W(W), .N(N), .ARQ(ARQ)) u (.*);
endmodule
