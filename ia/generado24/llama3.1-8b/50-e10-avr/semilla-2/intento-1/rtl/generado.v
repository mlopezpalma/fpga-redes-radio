module avr(
  input clk,
  input rst,
  input [111:0] msg,
  input [7:0] largo,
  input [31:0] val,
  output listo,
  output reg [7:0] dato,
  output reg dato_val,
  input dato_listo
);

reg [3:0] estado;
reg [7:0] texto;
reg [8:0] i;

always @(posedge clk) begin
  if (rst) begin
    stato <= 4'd0;
    texto <= 8'd0;
    listo <= 1'b0;
    dato_val <= 1'b0;
  end else begin
    case (estado)
      4'd0: // inicializado
        if (val && largo) begin
          stato <= 4'd1; // leer msg
          texto <= 8'd0;
          i <= 9'd0;
        end
        else begin
          stato <= 4'd3; // error
          listo <= 1'b1;
        end
      4'd1: // leer msg
        if (i < largo) begin
          dato <= msg[largo - 1 - i];
          texto <= {texto, msg[largo - 1 - i]};
          i <= i + 9'd1;
        end else begin
          stato <= 4'd2; // escribir texto
          listo <= 1'b0;
        end
      4'd2: // escribir texto
        if (i < 28) begin
          dato <= $fhex(msg[7 + i]);
          texto <= {texto, $fhex(msg[7 + i])};
          i <= i + 9'd1;
        end else begin
          stato <= 4'd3; // error
          listo <= 1'b1;
        end
      4'd3: // error
        dato_val <= 1'b0;
        dato <= 8'd0;
    endcase
  end

  if (estado == 4'd2) begin
    dato_val <= 1'b1;
    if (!dato_listo) listo <= 1'b1;
  end else if (estado == 4'd3) begin
    dato_val <= 1'b0;
    dato <= 8'd0;
  end

endmodule
