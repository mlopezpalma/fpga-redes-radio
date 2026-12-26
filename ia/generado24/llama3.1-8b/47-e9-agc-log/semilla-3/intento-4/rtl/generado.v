module agc_log #(
  parameter W = 12,
  parameter GW = 16,
  parameter GF = 8,
  parameter SL = 15,
  parameter REF = 512
) (
  input clk,
  input rst,
  input signed [W-1:0] ent,
  output reg signed [W-1:0] sal,
  output reg [GW-1:0] gan
);

reg [SL+GF-1:0] acc;
reg [GF-1:0] p;
reg [W-1:0] y;

always @(posedge clk) begin
  if (rst) begin
    acc <= 0;
    p <= 0;
    y <= 0;
  end else begin
    reg signed [W+GF-1:0] producto;
    reg signed [W-1:0] x = ent;

    // Multiplicación de la señal con la ganancia actual
    reg signed [W-1:0] g;
    g <= acc >> SL;
    producto[GF-1:0] = p * g;
    producto[W+:GF-1:0] = {g, producto[GF-1:0]};

    // Corrección multiplicativa de la ganancia
    acc <= (acc + (REF - abs(y)) << SL);

    // Limitación de la ganancia a valores válidos
    reg [SL+GF-1:0] nuevo_acc;
    nuevo_acc[SL+:GF-1:0] = {g, acc[SL+:GF-1:0]};
    nuevo_acc <= max(1 << SL, min((1 << (GW + SL)) - 1, nuevo_acc));

    // Actualización de los registros
    p <= producto >> GF;
    y <= max(-1 << (W-1), min(1 << (W-1) - 1, abs(producto)));
    acc <= nuevo_acc;

    // Calculo de la ganancia actualizada
    sal <= (acc >> SL);
    gan <= {acc[GW+:GF-1:0]};
  end
end

// Definición de constantes
parameter ACC_MIN = 1 << SL;
parameter LIM = (1 << (W - 1)) - 1;

endmodule
