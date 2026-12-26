module corrige_iq (
  input clk,
  input rst,
  input signed [11:0] i,
  input signed [11:0] q,
  input val,
  output reg signed [11:0] i_o,
  output reg signed [11:0] q_o,
  output reg val_o
);

  // Registro para almacenar la I retrasada
  reg signed [11:0] i_ant;
  
  // Registros para almacenar cambia y retrasa
  reg cambia, retrasa;

  always @(posedge clk) begin
    if (rst) begin
      // Reset a nivel alto
      i_o <= 'b0;
      q_o <= 'b0;
      val_o <= 'b0;
      cambia <= 1'b0; // Inicializa cambia y retrasa
      retrasa <= 1'b0;
    end else begin
      if (retrasa) begin
        // Retraso de una muestra válida
        i_ant <= i;
      end

      val_o <= val;

      if (val && !cambia) begin
        // Se actualiza la salida si hay una muestra válida y no se intercambian I y Q
        retrasa <= 1'b0; // Deja de retrasar I
      end else if (val) begin
        cambia <= ~cambia;
      end

      if (cambia) begin
        // Intercambio de I y Q
        q_o <= i;
        i_o <= q;
      end else begin
        // No se intercambian I y Q
        q_o <= i_ant;
        i_o <= q;
      end
    end
  end

endmodule
