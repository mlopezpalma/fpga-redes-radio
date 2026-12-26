module seis_pasos(
  input clk,
  input rst,
  input [2:0] hall, // {Ha, Hb, Hc}
  output sentido,
  output pwm,
  output reg [5:0] puertas, // {ah, al, bh, bl, ch, cl}
  output error
);

reg [3:0] codigo_hall;
reg [1:0] sentido_registro;

always @(posedge clk) begin
  if (rst) begin
    codigo_hall <= 4'b0000; // inicializar con cero
    sentido_registro <= 2'd0;
  end else begin
    case ({hall[2], hall[1], hall[0]})
      4'b000: // error: todo abierto y error = 1
        begin
          pwm <= 1'b0;
          puertas <= 6'd0;
          sentido_registro <= 2'd0;
          codigo_hall <= 4'b0000; // inicializar con cero
          error <= 1'b1;
        end
      default:
        // calcular la fem trapezoidal para cada sector de 60°
        case (codigo_hall)
          4'b0000: begin
            sentido_registro <= 2'd0; // par positivo
            pwm <= 1'b1; // conduce el transistor de arriba de fase a
            puertas[5] <= 1'b1;
            puertas[3] <= 1'b0;
            puertas[1] <= 1'b0;
          end
          4'b0001: begin
            sentido_registro <= 2'd1; // par negativo
            pwm <= 1'b1; // conduce el transistor de arriba de fase b
            puertas[5] <= 1'b0;
            puertas[3] <= 1'b1;
            puertas[1] <= 1'b0;
          end
          4'b0010: begin
            sentido_registro <= 2'd0; // par positivo
            pwm <= 1'b1; // conduce el transistor de arriba de fase c
            puertas[5] <= 1'b0;
            puertas[3] <= 1'b0;
            puertas[1] <= 1'b1;
          end
          4'b0011: begin
            sentido_registro <= 2'd1; // par negativo
            pwm <= 1'b1; // conduce el transistor de arriba de fase a
            puertas[5] <= 1'b1;
            puertas[3] <= 1'b0;
            puertas[1] <= 1'b0;
          end
          4'b0100: begin
            sentido_registro <= 2'd0; // par positivo
            pwm <= 1'b1; // conduce el transistor de arriba de fase b
            puertas[5] <= 1'b0;
            puertas[3] <= 1'b1;
            puertas[1] <= 1'b0;
          end
          4'b0101: begin
            sentido_registro <= 2'd1; // par negativo
            pwm <= 1'b1; // conduce el transistor de arriba de fase c
            puertas[5] <= 1'b0;
            puertas[3] <= 1'b0;
            puertas[1] <= 1'b1;
          end
        endcase
    end
  end

endmodule
