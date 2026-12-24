module aleatorizador (
  input clk,
  input rst,
  input carga,
  input [6:0] semilla,
  input autosinc,
  input deshacer,
  input x_val,
  input x,
  output reg y,
  output reg y_val
);

reg [6:0] r;
reg t, sal, entra;

initial begin
  $readmemh("aleatorizador.hex", r);
end

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    r <= 7'b1111111;
    y_val <= 1'b0;
    y <= 1'b0;
  end else begin
    t = r[3] ^ r[6];
    sal = x ^ t;
    if (~autosinc) begin
      entra = t;
    end else if (deshacer == 1'b1) begin
      entra = x;
    end else begin
      entra = sal;
    end
    if (carga == 1'b1 && y_val != 1'b1) begin // si no está cargando y carga es 1
      r <= semilla;
      y_val <= 1'b0; // cambiar a "no cargando"
    end else if (x_val == 1'b1 && y_val == 1'b0) begin // si estaba cargando y ahora x_val es 1
      r[5:0] = r[5:0];
      r[6] = entra;
      y_val <= 1'b1; // cambiar a "cargado"
    end else if (y_val != 1'b0) begin // si no está cargando y no estaba cargando
      y_val <= 1'b0; // cambiar a "no cargando"
    end
    y <= sal;
  end
end

endmodule
