module corrige_iq (
  input clk,
  input rst,
  input cambia,
  input retrasa,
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
  reg [1:0] estado;

  always @(posedge clk) begin
    if (rst) begin
      // Reset a nivel alto
      i_o <= 'b0;
      q_o <= 'b0;
      val_o <= 'b0;
      estado <= 'b00; // Inicializa el estado
    end else begin
      case (estado)
        2'b00: begin
          // Estado inicial
          if (val) begin
            i_ant <= i;
            estado <= 2'b01; // Pasa al estado de retraso
          end
        end
        2'b01: begin
          // Retraso de una muestra válida
          if (retrasa && val) begin
            i_o <= i_ant;
            q_o <= q;
            val_o <= 1'b1; // Indica que hay una muestra válida
            estado <= 2'b10; // Pasa al estado de intercambio
          end else if (!val) begin
            retrasa <= 1'b0; // Deja de retrasar I si no hay una muestra válida
            i_o <= q;
            q_o <= i_ant;
            val_o <= 1'b0; // Indica que no hay una muestra válida
            estado <= 2'b00; // Vuelve al estado inicial
          end
        end
        2'b10: begin
          // Intercambio de I y Q
          if (cambia) begin
            i_o <= q;
            q_o <= i_ant;
            val_o <= 1'b0; // Indica que no hay una muestra válida
            estado <= 2'b00; // Vuelve al estado inicial
          end else begin
            retrasa <= 1'b0; // Deja de retrasar I si no se intercambian I y Q
            i_o <= q;
            q_o <= i_ant;
            val_o <= 1'b0; // Indica que no hay una muestra válida
            estado <= 2'b00; // Vuelve al estado inicial
          end
        end
      endcase
    end
  end

endmodule
