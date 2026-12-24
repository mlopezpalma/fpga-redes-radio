// Árbitro de turno rotatorio (round-robin) de N peticiones.
// Cada ciclo concede el recurso a una sola de las peticiones activas: la primera
// a partir de ptr, en orden circular. Tras conceder a j, la prioridad pasa a j+1.
module arbitro #(
  parameter N = 4                         // número de peticionarios
) (
  input  wire         clk,
  input  wire         rst,                // síncrono, activo alto
  input  wire [N-1:0] req,                // peticiones (nivel)
  output reg  [N-1:0] gnt                 // concesión registrada, un solo bit
);
  localparam PW = (N > 1) ? $clog2(N) : 1;

  reg [PW-1:0] ptr;                       // quién tiene ahora la prioridad
  reg [PW-1:0] idx;                       // ganador (combinacional)
  reg          hay;                       // alguna petición activa
  integer k, j;

  // Busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda.
  always @(*) begin
    idx = 0;
    hay = 1'b0;
    for (k = N - 1; k >= 0; k = k - 1) begin
      j = ptr + k;
      if (j >= N) j = j - N;              // módulo N sin divisor
      if (req[j]) begin
        idx = j;
        hay = 1'b1;
      end
    end
  end

  always @(posedge clk) begin
    if (rst) begin
      gnt <= 0;
      ptr <= 0;
    end else begin
      gnt <= 0;
      if (hay) begin
        gnt[idx] <= 1'b1;
        ptr      <= (idx == N - 1) ? 0 : idx + 1;
      end
    end
  end

`ifdef FORMAL
  // Invariante para la inducción: con N que no es potencia de dos, ptr
  // tiene valores que no se alcanzan (p. ej. 5, 6 y 7 con N = 5).
  // Tras el primer flanco (el de reset), nunca vale N o más.
  reg f_arrancado = 1'b0;
  always @(posedge clk) f_arrancado <= 1'b1;
  always @(*) if (f_arrancado) assert (ptr < N);
`endif
endmodule
