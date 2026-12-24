module nco (
  input wire clk,
  input wire rst,
  input wire [N-1:0] fcw,
  output reg signed [(A-1):0] seno,
  output reg signed [(A-1):0] coseno);

parameter N = 32; // bits del acumulador de fase
parameter P = 12; // bits de fase que direccionan la tabla
parameter A = 16; // bits de la amplitud (con signo)
parameter M = P - 2;

reg [N-1:0] fase;
reg signed [(A-2):0] ms, mc;
reg [M-1:0] dir_s, dir_c;
wire neg_s, neg_c;

integer i;

// Tabla de valores de seno y coseno
parameter tabla = {
  // valores calculados con una herramienta para evitar problemas de precisión
  16'd-32768, 16'd-32768, 16'd-32767,
  16'd-32766, 16'd-32765, 16'd-32764,
  ...
};

initial begin
  // leer tabla desde archivo .hex
  $readmemh("nco.hex", tabla);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    fase <= {N{1'b0}};
  end else begin
    // etapa 1: acumulador de fase
    fase <= fase + fcw;
    // etapa 2: cuadrante y dirección
    dir_s = (~fase[N-1:P] & (fase[N-P-1] == 1'b0)) ? {M{1'bx}} : {dir_s[M-1:0]};
    dir_c = (~fage[N-1:P] & (fase[N-P-1] == 1'b0)) ? {{2**M}{dir_c[M-1:0]}} : {dir_c[M-1:0]};
    neg_s = fase[N-1];
    neg_c = fase[N-1];
    // etapa 3: lectura síncrona de la tabla
    ms = tabla[dir_s];
    mc = tabla[dir_c];
    ns = neg_s;
    nc = neg_c;
    // etapa 4: signo
    seno <= (ns == 1'b1) ? -signed({1'bx, ms}) : signed({1'bx, ms});
    coseno <= (nc == 1'b1) ? -signed({1'bx, mc}) : signed({1'bx, mc});
  end
end

endmodule
