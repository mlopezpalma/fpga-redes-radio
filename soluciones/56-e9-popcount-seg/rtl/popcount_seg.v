// Popcount segmentado de N bits (ejercicio 50.9): el árbol de 56a partido
// en dos etapas. Etapa 1: cuatro popcount de N/4 bits con su registro.
// Etapa 2: suma de los cuatro, registrada. Latencia: 2 ciclos.
module popcount_seg #(
  parameter N = 64,                       // potencia de 2, >= 4
  parameter W = 7                         // log2(N) + 1
) (
  input  wire         clk,
  input  wire [N-1:0] x,
  output reg  [W-1:0] c
);
  localparam N4 = N / 4;
  wire [W-3:0] p0, p1, p2, p3;            // log2(N/4) + 1 bits
  popcount #(.N(N4), .W(W-2)) u0 (.x(x[N4-1:0]),      .c(p0));
  popcount #(.N(N4), .W(W-2)) u1 (.x(x[2*N4-1:N4]),   .c(p1));
  popcount #(.N(N4), .W(W-2)) u2 (.x(x[3*N4-1:2*N4]), .c(p2));
  popcount #(.N(N4), .W(W-2)) u3 (.x(x[N-1:3*N4]),    .c(p3));
  reg [W-3:0] r0, r1, r2, r3;
  always @(posedge clk) begin
    r0 <= p0;  r1 <= p1;  r2 <= p2;  r3 <= p3;           // etapa 1
    c  <= ({2'b00, r0} + r1) + ({2'b00, r2} + r3);       // etapa 2
  end
endmodule
