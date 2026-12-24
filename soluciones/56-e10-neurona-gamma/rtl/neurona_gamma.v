// Neurona binaria con umbral en los dos sentidos (ejercicio 50.10): en vez
// de negar los pesos cuando gamma < 0, un bit «neg» invierte la comparación.
// Cada ciclo con ent_val: N bits de entrada y de pesos; al final (ult),
// h = (pc >= T) si neg = 0, o h = (pc <= T) si neg = 1.
module neurona_gamma #(
  parameter N  = 16,                      // bits por ciclo
  parameter BT = 10                       // bits del contador y del umbral
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          ent_val,
  input  wire          pri,               // primer trozo: borra el contador
  input  wire          ult,               // último trozo: decide
  input  wire [N-1:0]  x,
  input  wire [N-1:0]  w,
  input  wire [BT-1:0] umbral,
  input  wire          neg,
  output reg           val_sal,
  output reg           h,
  output reg  [BT-1:0] cuenta
);
  localparam BS = $clog2(N) + 1;
  wire [BS-1:0] pc;
  popcount #(.N(N), .W(BS)) u (.x(~(x ^ w)), .c(pc));
  wire [BT-1:0] suma = (pri ? {BT{1'b0}} : cuenta) + pc;
  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (rst) cuenta <= 0;
    else if (ent_val) begin
      cuenta <= suma;
      if (ult) begin
        val_sal <= 1'b1;
        h <= neg ? (suma <= umbral) : (suma >= umbral);
      end
    end
  end
endmodule
