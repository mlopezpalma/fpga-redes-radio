// Media de ventana: y = round(suma / N), N = 2^L; la mitad redondea hacia +inf.
// Reutiliza suma_ventana de hdl/07a y añade un registro: suma, desplaza y redondea.
module media_ventana #(
  parameter int W   = 12,
  parameter int N   = 8,    // potencia de dos
  parameter int ARQ = 2
) (
  input  logic                clk,
  input  logic                rst,
  input  logic                ent_val,
  input  logic signed [W-1:0] x,
  output logic                sal_val,
  output logic signed [W-1:0] y
);
  localparam int L  = $clog2(N);
  localparam int WS = W + L;
  logic signed [WS-1:0] s;
  logic                 s_val;

  suma_ventana #(.W(W), .N(N), .ARQ(ARQ)) u_suma (
    .clk, .rst, .ent_val, .x, .sal_val(s_val), .y(s)
  );

  // (s + N/2) >>> L: el resultado cabe en W bits (ver la solución)
  logic signed [WS:0] r;
  assign r = (WS+1)'(s) + (WS+1)'(N / 2);
  always_ff @(posedge clk) begin
    if (rst) sal_val <= 1'b0;
    else     sal_val <= s_val;
    y <= W'(r >>> L);
  end
endmodule
