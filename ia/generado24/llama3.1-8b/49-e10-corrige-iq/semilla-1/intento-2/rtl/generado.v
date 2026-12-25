module corrige_iq (
  input  wire clk,
  input  wire rst,
  input  wire cambia,
  input  wire retrasa,
  input  signed [11:0] i,
  input  signed [11:0] q,
  input  reg val,

  output reg signed [11:0] i_o,
  output reg signed [11:0] q_o,
  output reg val_o
);

reg signed [11:0] i_ant;
reg val_reg;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    i_ant <= 'd0;
    val_reg <= 'd0;
  end else begin
    if (retrasa && val_reg) begin
      i_ant <= i;
    end
    val_reg <= val;
  end
end

always @(posedge clk or posedge rst) begin
  if (rst) begin
    i_o <= 'd0;
    q_o <= 'd0;
    val_o <= 'd0;
  end else begin
    if (cambia) begin
      i_o <= q;
      q_o <= i_ant;
    end else begin
      i_o <= i_ant;
      q_o <= q;
    end
    val_o <= val_reg;
  end
end

endmodule
