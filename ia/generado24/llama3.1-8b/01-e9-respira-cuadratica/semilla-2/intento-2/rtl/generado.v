module respira_cuadratica #(
  parameter N = 25,
  parameter W = 8
) (
  input clk,
  input rst,
  output reg led_respira
);

// Contador libre de N bits
reg [N-1:0] cuenta;

// Calculo del brillo cuadratico
wire [(W-1):0] brillo;

// Invertir los bits N-2 … N-1-W de la cuenta si el bit N-1 vale 1
wire [(N-2):0] b;
assign b = (cuenta[N-1] == 1'b1) ? ~({cuenta[N-1], cuenta[(N-2):W]} & (1 << W)) : {cuenta[N-1], cuenta[(N-2):W]};

// Calculo del brillo cuadrático
function [7:0] brillo_q;
  input [N-1:0] cuenta;
  begin
    reg m = (1 << W) - 1;
    reg rampa = (cuenta >> (N - 1 - W)) & m;
    reg b = (~rampa & m);
    return (b * b) >> W;
  end
endfunction

// Compara el valor actual de la cuenta con el brillo cuadrático
assign led_respira = ((cuenta[W-1:0] < brillo_q(cuenta)) && (cuenta != cuenta[prev])) || (!rst);

reg [N-1:0] prev;
always @(posedge clk)
  if (rst)
    begin
      cuenta <= 0;
      led_respira <= 0;
      prev <= 0;
    end
  else
    begin
      cuenta <= cuenta + 1;
      prev <= cuenta;
    end

endmodule
