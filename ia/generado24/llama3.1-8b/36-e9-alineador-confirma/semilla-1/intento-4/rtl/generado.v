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
    if ((prev_val >> 3) == COMAS[desfase_reg]) || ((ent_val >> 3) == COMAS[desfase_reg])) begin
      sal_temp <= {1'b1, ent_val[8:0]};
    end else begin
      sal_temp <= {1'b0, 10'd0};
    end
    
    // Actualizamos los registros para la palabra siguiente
    if (sal_temp != {1'b0, 10'd0}) begin
      pend_val <= {10'd0};
    end else begin
      if ((prev_val == sal_temp) && (desfase_reg == pend_val)) begin
        pend_val <= {10'd0};
      end else if ((sal_temp != prev_val) && (pend_val == {10'd0})) begin
        pend_val <= ent_val;
      end
    end
    
    // Comprobamos si debemos cambiar de desfase
    if (!bloqueado && (desfase_reg != desfase)) begin
      desfase <= desfase_reg;
      bloqueado <= 1'b1;
    end
    
    sal <= sal_temp;
    coma <= (sal_temp != {1'b0, 10'd0}) ? 1'b1 : 1'b0;
    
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
