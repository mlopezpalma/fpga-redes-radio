// NCO en VHDL-2005: el mismo diseño que rtl/nco.v, con la tabla
// calculada al elaborar (ieee.math_real) en vez de leída de un fichero.

module nco (
  input clk,
  input rst,
  input [31:0] fcw,
  output signed [15:0] seno,
  output signed [15:0] coseno
);

parameter N = 32;   // bits del acumulador de fase
parameter P = 12;   // bits de fase que direccionan la tabla
parameter A = 16;  // bits de la amplitud (con signo)

reg [N-1:0] fase;
reg [P-1:0] ps, pc;
reg [M-1:0] dir_s, dir_c;
reg neg_s, neg_c;

wire [A-2:0] ms, mc;

integer i;

// tabla de valores calculada en el inicio
reg [A-2:0] TABLA [2**M - 1:0];

initial begin
  for (i = 0; i < 2**M; i++) begin
    TABLA[i] = $signed($fmod(2**(A-1) * sin(M_PI / 2.0 * (real(i + 0.5) / real(2**M))), 2**(A-1)));
  end
end

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    fase <= {N{1'b0}};
  end else begin
    // etapa 1: acumulador de fase
    fase <= fase + $signed(fcw);
    // etapa 2: cuadrante y dirección
    ps = fase[N-1:N-P];
    pc = ps + 2**M;
    dir_s = (ps[M] == 1'b0) ? {M{ps}} : ~{M{ps}};
    dir_c = (pc[M] == 1'b0) ? {M{pc}} : ~{M{pc}};
    neg_s = ps[P-1];
    neg_c = pc[P-1];
    // etapa 3: lectura síncrona de la tabla
    ms = TABLA[to_signed(dir_s, M)];
    mc = TABLA[to_signed(dir_c, M)];
    ns = neg_s;
    nc = neg_c;
    // etapa 4: signo
    seno   = (ns == 1'b1) ? -$signed({1'b0, ms}) : $signed({1'b0, ms});
    coseno <= (nc == 1'b1) ? -$signed({1'b0, mc}) : $signed({1'b0, mc});
  end
end

endmodule
