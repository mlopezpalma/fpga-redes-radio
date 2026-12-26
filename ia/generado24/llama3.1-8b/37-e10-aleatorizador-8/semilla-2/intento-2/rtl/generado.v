module aleatorizador8(
  input clk,
  input rst_n, // alto
  input carga,
  input [6:0] semilla,
  input autosinc,
  input deshacer,
  output x_val,
  output reg y[7:0],
  output reg y_val
);

// Polinomio x^7 + x^4 + 1 (IEEE 802.11 y DVB)
parameter LATENCIA = 1;

// Registros internos
reg [6:0] r;
reg t, entra;

// Paso de un bit en el aleatorizador
function [6:0] paso (
  input [6:0] r,
  input x,
  input autosinc,
  input deshacer
);
  t = ((r >> 3) ^ (r >> 6)) & 1;
  y = x ^ t;
  entra = (x if deshacer else y) if autosinc else t;
  return {r << 1, entra} & 7'h7F;
endfunction

// Procesar un byte en el aleatorizador
function [6:0] procesa (
  input x,
  input carga,
  input [6:0] semilla
);
  if (carga) r = semilla;
  else begin
    r <= paso(r, x[7], autosinc, deshacer);
    y_val <= x_val && ~carga;
  end
  return {r << 1, entra} & 7'h7F;
endfunction

// Comportamiento del aleatorizador
always @(posedge clk or posedge rst_n) begin
  if (~rst_n) begin
    r <= 7'h7F;
    y_val <= 0;
  end else begin
    if (carga) begin
      r <= semilla;
      x_val <= 1;
    end else begin
      r <= procesa(x[0], carga, r);
      x_val <= 1;
    end
  end
end

// Salidas del aleatorizador
assign y = {r[6], r << 7};
assign y_val = x_val && ~carga;

endmodule
