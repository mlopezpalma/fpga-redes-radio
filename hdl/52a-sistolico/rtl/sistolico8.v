// Envoltorio para el banco: el mismo array con N = 8 (64 PE)
module sistolico8 (
  input  wire            clk, rst, ent_val, ent_pri, ent_ult,
  input  wire [63:0]     a_col, b_fila,
  output wire            sal_val,
  output wire [8*8*24-1:0] c
);
  sistolico #(.N(8), .W(8), .ACC(24)) u (
    .clk(clk), .rst(rst), .ent_val(ent_val), .ent_pri(ent_pri), .ent_ult(ent_ult),
    .a_col(a_col), .b_fila(b_fila), .sal_val(sal_val), .c(c));
endmodule
