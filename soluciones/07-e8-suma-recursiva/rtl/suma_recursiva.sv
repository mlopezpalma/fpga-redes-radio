// Suma de ventana recursiva: y[n] = y[n-1] + x[n] - x[n-N].
// Un sumador y un restador para cualquier N; los mismos puertos que suma_ventana.
module suma_recursiva #(
  parameter int W = 12,
  parameter int N = 8
) (
  input  logic                          clk,
  input  logic                          rst,
  input  logic                          ent_val,
  input  logic signed [W-1:0]           x,
  output logic                          sal_val,
  output logic signed [W+$clog2(N)-1:0] y
);
  localparam int WS = W + $clog2(N);
  logic signed [W-1:0] v [N];   // las N últimas muestras; v[N-1] es la que sale

  always_ff @(posedge clk) begin
    if (rst) begin
      for (int i = 0; i < N; i++) v[i] <= '0;
      y       <= '0;
      sal_val <= 1'b0;
    end else begin
      sal_val <= ent_val;
      if (ent_val) begin
        v[0] <= x;
        for (int i = 1; i < N; i++) v[i] <= v[i-1];
        // los desbordes intermedios no importan: el resultado final cabe en WS bits
        y <= y + WS'(x) - WS'(v[N-1]);
      end
    end
  end
endmodule
