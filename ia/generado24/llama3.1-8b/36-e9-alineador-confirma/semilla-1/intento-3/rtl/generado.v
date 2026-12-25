module alineador_confirma(
  input clk,
  input rst,
  input [9:0] ent_val,
  input [9:0] ent,
  output reg [9:0] sal,
  output reg coma,
  output reg bloqueado,
  output reg [3:0] desfase
);

// Constantes para las comas
parameter COMAS = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0,
                   1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0};

// Función para comprobar si una palabra es candidata
function [9:0] candidato;
  input [9:0] prev,
             ent,
             desfase;
  begin
    // Comprobamos las condiciones de la solución del ejercicio 9 del capítulo 36
    if ((prev >> 3) == COMAS[desfase]) || ((ent >> 3) == COMAS[desfase])) return {1'b1, ent[8:0]};
    else return {1'b0, 10'd0};
  end
endfunction

// Registros para almacenar la información actual
reg [9:0] prev_val;
reg [9:0] pend_val;
reg [3:0] desfase_reg;

always @(posedge clk) begin
  // Reestablecemos los valores en el reloj positivo si se produce un reset
  if (rst) begin
    sal <= {10'd0};
    coma <= 1'b0;
    bloqueado <= 1'b0;
    desfase <= {4'd0};
    prev_val <= {10'd0};
    pend_val <= {10'd0};
    desfase_reg <= {4'd0};
  end
  else begin
    // Comprobamos si la palabra actual es una candidata
    reg [9:0] sal_temp;
    sal_temp <= (candidato(prev_val, ent_val, desfase_reg) != {1'b0, 10'd0}) ? {1'b1, ent_val[8:0]} : {1'b0, 10'd0};
    sal <= sal_temp;
    coma <= (sal_temp != {1'b0, 10'd0}) ? 1'b1 : 1'b0;
    
    // Comprobamos si debemos cambiar de desfase
    if (!bloqueado && (desfase_reg != desfase)) begin
      desfase <= desfase_reg;
      bloqueado <= 1'b1;
    end
    
    // Comprobamos si la palabra actual es una coma en el mismo desfase que pend_val
    if ((sal_temp == {1'b0, 10'd0}) && (desfase_reg == pend_val)) begin
      pend_val <= {10'd0};
    end
    
    // Comprobamos si la palabra actual es una coma en un nuevo desfase y pend_val está vacío
    if ((sal_temp != {1'b0, 10'd0}) && (pend_val == {10'd0})) begin
      pend_val <= ent_val;
    end
    
    // Actualizamos los registros para la palabra siguiente
    prev_val <= ent_val;
    desfase_reg <= desfase;
  end
end

// Comenzamos con el primer valor de la palabra anterior y el desfase inicial en cero
initial begin
  prev_val <= {10'd0};
  desfase_reg <= {4'd0};
end

endmodule
