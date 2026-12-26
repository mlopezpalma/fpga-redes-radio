module vad(
  input clk,
  input rst,
  input [15:0] val, // banda actual
  input [3:0] b,    // bandas 0 a 15
  input [7:0] l,    // energía de la banda actual
  output reg val_sal, // salida registrada (un ciclo por trama)
  output reg voz,
  output wire [11:0] s // suma de las 16 energías de la trama
);

parameter UMBRAL = 550;
parameter H = 4;

reg [3:0] cnt; // contador de tramas colgadas

always @(posedge clk) begin
  if (rst) begin
    val_sal <= 1'b0;
    voz <= 1'b0;
    cnt <= 4'd0;
    s <= 12'd0; // inicializar la suma a cero
  end else begin
    val_sal <= ~|cnt;
    voz <= |cnt || (s > UMBRAL);
    s <= s + l; // actualizar la suma en cada ciclo
    if (voz) begin
      cnt <= H;
    end else begin
      cnt <= cnt - 1;
    end
  end
end

endmodule
