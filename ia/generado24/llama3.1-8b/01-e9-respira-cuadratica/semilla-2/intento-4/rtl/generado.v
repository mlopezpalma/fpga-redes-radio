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
reg [N-1:0] prev;

// Calculo del brillo cuadratico
wire [(W-1):0] brillo;

// Invertir los bits N-2 … N-1-W de la cuenta si el bit N-1 vale 1
assign b = (cuenta[N-1] == 1'b1) ? ~({cuenta[N-1], cuenta[(N-2):W]} & (1 << W)) : {cuenta[N-1], cuenta[(N-2):W]};

// Calculo del brillo cuadrático
function [7:0] brillo_q;
  input [N-1:0] cuenta;
  begin
    reg m = (1 << W) - 1;
    reg rampa = (cuenta >> (N - 1 - W)) & m;
    return (~rampa & m);
  end
endfunction

// Compara el valor actual de la cuenta con el brillo cuadrático
wire led_respira_wire;
assign led_respira_wire = ((cuenta[W-1:0] < (brillo_q(cuenta))) && (cuenta != prev));

// Sincronización del contador
always @(posedge clk)
  if (rst)
    begin
      cuenta <= 0;
      prev <= 0;
      led_respira <= 0;
    end
  else
    begin
      cuenta <= cuenta + 1;
      prev <= cuenta;
    end

assign led_respira = led_respira_wire;

endmodule
