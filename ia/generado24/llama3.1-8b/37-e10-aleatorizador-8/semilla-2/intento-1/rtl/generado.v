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
  else r = paso(r, x[7], autosinc, deshacer);
  y_val <= x_val && ~carga;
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
      r <= procesa(x[0], carga, r, autosinc, deshacer);
      x_val <= 1;
    end
  end
end

// Salidas del aleatorizador
assign y = {y[7], r[6]};
assign y_val = x_val && ~carga;

// Módulo de prueba
initial begin
  $dumpfile("37c-aleatorizador.vcd");
  $dumpvars(0, aleatorizador8);
  // Secuencia de la norma 802.11
  secuencia_80211();
  // Veinte tramas al azar en los tres modos (semilla 32)
  for (int i = 0; i < 20; i++) begin
    #10;
    autosinc <= i % 3 == 1 ? 1 : 0;
    deshacer <= i % 3 == 2 ? 1 : 0;
    semilla <= 32;
    carga <= 1;
    repeat (8) begin
      #10;
      x[7:0] <= $random(8);
    end
    carga <= 0;
  end
end

// Función de secuencia de la norma 802.11
function void secuencia_80211();
  for (int i = 0; i < 127; i++) begin
    #10;
    x[7:0] <= 8'h00;
  end
end

endmodule
