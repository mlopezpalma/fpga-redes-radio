module aleatorizador (
  input clk,
  input rst,
  input carga,
  input [6:0] semilla,
  input autosinc,
  input deshacer,
  input x_val,
  input x,
  output y,
  output reg y_val
);

reg [6:0] r;
reg t, sal, entra;

reg [1:0] estado; // nuevo registro para almacenar el estado de carga

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    r <= 7'b1111111;
    y_val <= 1'b0;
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
    if (carga == 1'b1 && estado != 2'b11) begin // si no está cargando y carga es 1
      r <= semilla;
      estado <= 2'b10; // cambiar a "cargando"
    end else if (x_val == 1'b1 && estado == 2'b10) begin // si estaba cargando y ahora x_val es 1
      r[5:0] = r[5:0];
      r[6] = entra;
      estado <= 2'b11; // cambiar a "cargado"
    end else if (estado != 2'b00) begin // si no está cargando y no estaba cargando
      estado <= 2'b00; // cambiar a "no cargando"
    end
    y_val <= x_val & ~carga;
  end
  y <= sal;
end

initial begin
  $readmemh("aleatorizador.hex", r);
end

endmodule
