// Divisor secuencial con restauración: q = x / n, un bit por ciclo (ejercicio 28.10).
// inicio carga x y n; listo sube WX + 1 ciclos después con el cociente en q.
module divisor #(
  parameter WX = 24,                 // bits del dividendo (Sx)
  parameter WN = 15                  // bits del divisor (N)
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          inicio,
  input  wire [WX-1:0] x,
  input  wire [WN-1:0] n,
  output reg           listo,
  output reg  [WX-1:0] q
);
  localparam CW = $clog2(WX + 1);
  reg [WN:0]   r;                    // resto parcial, un bit más que n
  reg [WX-1:0] xs;                   // dividendo que va saliendo por arriba
  reg [WN-1:0] d;
  reg [CW-1:0] k;                    // bits que faltan
  wire [WN:0]  prueba = {r[WN-1:0], xs[WX-1]};
  wire         cabe   = prueba >= {1'b0, d};
  always @(posedge clk) begin
    listo <= 1'b0;
    if (inicio) begin
      r <= 0; xs <= x; d <= n; k <= WX; q <= 0;
    end else if (k != 0) begin
      r  <= cabe ? prueba - {1'b0, d} : prueba;
      xs <= xs << 1;
      q  <= {q[WX-2:0], cabe};
      k  <= k - 1'b1;
      listo <= (k == 1);
    end
    if (rst) begin
      k <= 0; listo <= 1'b0;
    end
  end
endmodule
