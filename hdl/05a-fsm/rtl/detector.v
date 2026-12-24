// Detector de la secuencia 1011, con solape: una máquina de cinco estados
// (lo que se lleva reconocido: nada, 1, 10, 101, 1011) y dos salidas.
module detector #(
  parameter ONEHOT = 1     // 1: un biestable por estado; 0: binario
) (
  input  wire clk,
  input  wire rst,
  input  wire x,           // un bit de entrada por ciclo
  output wire moore,       // 1 el ciclo después del último bit de 1011
  output wire mealy        // 1 en el mismo ciclo del último bit
);
  localparam WS = ONEHOT ? 5 : 3;
  (* fsm_encoding = "none" *) reg [WS-1:0] estado;

  generate
    if (ONEHOT) begin : uno_caliente
      // cada biestable se enciende si lo estaba alguno de sus predecesores
      always @(posedge clk)
        if (rst)
          estado <= 5'b00001;
        else begin
          estado[0] <= ~x & (estado[0] | estado[2]);
          estado[1] <=  x & (estado[0] | estado[1] | estado[4]);
          estado[2] <= ~x & (estado[1] | estado[3] | estado[4]);
          estado[3] <=  x &  estado[2];
          estado[4] <=  x &  estado[3];
        end
      assign moore = estado[4];
      assign mealy = estado[3] & x;
    end else begin : binario
      always @(posedge clk)
        if (rst)
          estado <= 3'd0;
        else
          case (estado)
            3'd0:    estado <= x ? 3'd1 : 3'd0;
            3'd1:    estado <= x ? 3'd1 : 3'd2;
            3'd2:    estado <= x ? 3'd3 : 3'd0;
            3'd3:    estado <= x ? 3'd4 : 3'd2;
            default: estado <= x ? 3'd1 : 3'd2;   // 4 (y 5, 6, 7)
          endcase
      assign moore = (estado == 3'd4);
      assign mealy = (estado == 3'd3) & x;
    end
  endgenerate
endmodule
