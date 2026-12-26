// fm_producto.v

module fm_producto(
  input clk,
  input rst,
  input signed [W-1:0] i_ent,
  input signed [W-1:0] q_ent,
  output reg signed [W+1:0] val_sal,
  output reg signed [W+1:0] frec
);

parameter W = 16;

reg signed [W-1:0] i_reg, q_reg;
reg signed [2*W-1:0] producto1, producto2;

always @(posedge clk) begin
  if (rst) begin
    i_reg <= 'b0;
    q_reg <= 'b0;
  end else begin
    i_reg <= i_ent;
    q_reg <= q_ent;
  end
end

producto_multiplicador producto1_inst(
  .clk(clk),
  .i(i_reg),
  .q(q_reg),
  .sal(producto1)
);

producto_multiplicador producto2_inst(
  .clk(clk),
  .i(q_reg),
  .q(i_reg),
  .sal(producto2)
);

assign val_sal = producto1 + producto2;

// Agregue un módulo para calcular la frecuencia
reg signed [W+1:0] freq_calc;
always @(posedge clk) begin
  if (rst) begin
    freq_calc <= 'b0;
  end else begin
    freq_calc <= (producto1 - producto2) >> (W-1);
  end
end

assign frec = freq_calc;

endmodule

module producto_multiplicador(
  input clk,
  input signed [W-1:0] i,
  input signed [W-1:0] q,
  output reg signed [2*W-1:0] sal
);

reg signed [2*W-1:0] producto;

always @(posedge clk) begin
  producto = (i * q[15:0]) + ((q * i)[15:0]);
end

assign sal = producto;

endmodule
