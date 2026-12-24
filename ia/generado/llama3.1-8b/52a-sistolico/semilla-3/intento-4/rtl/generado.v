module 47a_sistolico(
  input rst,
  input clk,
  output [ACC-1:0] c,
  output sal_val
);

parameter N = 4;
parameter W = 8;
parameter ACC = 24;

reg [(N*N*W)-1:0] a_col_reg, b_fila_reg;
reg [(N*N*W)-1:0] producto_reg;
reg [ACC-1:0] acumulador;
reg ent_val, ent_pri, ent_ult;
reg [(N*N*W)-1:0] c_reg;

wire [ACC-1:0] salida;

always @(posedge clk)
  begin
    if (rst)
      begin
        a_col_reg <= '0;
        b_fila_reg <= '0;
        producto_reg <= '0;
        acumulador <= '0;
        ent_val <= 0;
        ent_pri <= 0;
        ent_ult <= 0;
        c_reg <= '0;
        sal_val <= 0;
      end
    else if (ent_val)
      begin
        a_col_reg <= producto_reg;
        b_fila_reg <= producto_reg;
        acumulador <= producto_reg;
        ent_pri <= 1;
        ent_ult <= producto_reg[N*N-1];
      end
    else if (ent_pri && !ent_ult)
      begin
        producto_reg <= a_col_reg | b_fila_reg;
      end
    else if (!ent_val && ent_pri && ent_ult)
      begin
        c_reg <= acumulador + producto_reg;
        sal_val <= 1;
      end
  end

always @(posedge clk)
  begin
    if (!rst)
      begin
        if (ent_val || ent_pri || ent_ult)
          begin
            salida <= {c_reg[N*N*(N*i+j+ACC-1):N*N*j+ACC-1]};
          end
      end
  end

assign c = salida;

endmodule
