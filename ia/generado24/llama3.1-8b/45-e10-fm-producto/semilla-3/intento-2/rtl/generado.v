// fm_producto.v

module fm_producto #(parameter W = 16) (
  input clk,
  input rst,
  input [W-1:0] i_ent, q_ent,
  output signed [(W+1):0] val_sal,
  output signed [(W+1):0] frec
);

reg signed [W-1:0] i_reg, q_reg;
reg signed [W-1:0] i_reg2, q_reg2;

always @(posedge clk) begin
  if (rst) begin
    i_reg <= 'b0;
    q_reg <= 'b0;
    i_reg2 <= 'b0;
    q_reg2 <= 'b0;
  end else begin
    i_reg <= i_ent;
    q_reg <= q_ent;
  end
end

always @(posedge clk) begin
  if (rst) begin
    i_reg2 <= 'b0;
    q_reg2 <= 'b0;
  end else begin
    i_reg2 <= i_reg;
    q_reg2 <= q_reg;
  end
end

reg signed [(W+1):0] producto;

always @(posedge clk) begin
  if (rst) begin
    producto <= 'b0;
  end else begin
    producto <= ((i_reg * q_reg - q_reg2 * i_reg2));
  end
end

assign val_sal = producto >> (W-1);
assign frec = producto;

endmodule
