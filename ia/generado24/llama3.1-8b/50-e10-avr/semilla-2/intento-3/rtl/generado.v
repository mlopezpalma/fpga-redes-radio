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

function [7:0] hex_to_ascii;
input [3:0] hex;

begin
  case (hex)
    4'd0: hex_to_ascii = 8'd48; // '0'
    4'd1: hex_to_ascii = 8'd49; // '1'
    4'd2: hex_to_ascii = 8'd50; // '2'
    4'd3: hex_to_ascii = 8'd51; // '3'
    4'd4: hex_to_ascii = 8'd52; // '4'
    4'd5: hex_to_ascii = 8'd53; // '5'
    4'd6: hex_to_ascii = 8'd54; // '6'
    4'd7: hex_to_ascii = 8'd55; // '7'
    4'd8: hex_to_ascii = 8'd56; // '8'
    4'd9: hex_to_ascii = 8'd57; // '9'
    4'dA: hex_to_ascii = 8'd65; // 'A'
    4'dB: hex_to_ascii = 8'd66; // 'B'
    4'dC: hex_to_ascii = 8'd67; // 'C'
    4'dD: hex_to_ascii = 8'd68; // 'D'
    4'dE: hex_to_ascii = 8'd69; // 'E'
    4'dF: hex_to_ascii = 8'd6A; // 'F'
    default: hex_to_ascii = 8'd0;
  endcase
end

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
          casez (msg[7 + i][3:0])
            4'd0, 4'dA: dato <= 8'd42; // '*'
            4'd1, 4'dB: dato <= 8'd54; // ';'
            default: dato <= hex_to_ascii[msg[7 + i][3:0]];
          endcase
          texto <= {texto, dato};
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
