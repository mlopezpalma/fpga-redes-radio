module nco (
  input clk,
  input rst,
  input [N-1:0] fcw,
  output signed [A-1:0] seno,
  output signed [A-1:0] coseno);

  parameter N = 32;   // bits del acumulador de fase
  parameter P = 12;   // bits de fase que direccionan la tabla
  parameter A = 16;   // bits de la amplitud (con signo)

  reg [N-1:0] fase;
  reg [P-1:0] ps, pc;
  reg [M-1:0] dir_s, dir_c;
  wire neg_s, neg_c;
  reg [A-2:0] ms, mc;

  localparam M = P - 2;

  // Tabla calculada al elaborar
  parameter [0:M*8-1:0] tabla = {
    {A-2{1'b0}}, {A-2{1'b0}}, ..., {A-2{1'b0}}};
  for (k = 0; k < M; k++) begin
    tabla[k*M + A-2: k*M] = {{A-2{k sin(2.0 * 3.14159265358979323846 / 2**M * (double'(k+0.5) / double'(2**P)))}};
  end

  initial begin
    $readmemh("nco.hex", tabla);
  end

  always @(posedge clk) begin
    if (rst == 1) begin
      fase <= {N{1'b0}};
    end else begin
      // Etapa 1: acumulador de fase
      fase <= fase + fcw;

      // Etapa 2: cuadrante y dirección
      ps = fase[N-1:P];
      pc = ps + 2**M;
      dir_s = ~ps[M-1:0] when (ps[M] == 1) else ps[M-1:0];
      dir_c = ~pc[M-1:0] when (pc[M] == 1) else pc[M-1:0];

      // Etapa 3: lectura síncrona de la tabla
      ms = tabla[dir_s[M-1:0]];
      mc = tabla[dir_c[M-1:0]];

      // Etapa 4: signo
      neg_s <= ps[P-1];
      neg_c <= pc[P-1];

      seno   <= -signed({ms, {A-2{1'b0}}} when (neg_s == 1) else signed({ms, {A-2{1'b0}}});
      coseno <= -signed({mc, {A-2{1'b0}}} when (neg_c == 1) else signed({mc, {A-2{1'b0}}});
    end
  end

endmodule
