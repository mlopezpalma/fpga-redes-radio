module corrige_iq (
  input  wire clk,
  input  wire rst,
  input  wire cambia,
  input  wire retrasa,
  input  signed [11:0] i,
  input  signed [11:0] q,
  input  wire val,
  output reg signed [11:0] i_o,
  output reg signed [11:0] q_o,
  output reg val_o
);

reg signed [11:0] i_ant;

always @(posedge clk) begin
  if (rst) begin
    i_ant <= 'b0;
  end else begin
    if (val) begin
      i_ant <= i;
    end
  end
end

always @(posedge clk) begin
  if (rst) begin
    i_o <= 'b0;
    q_o <= 'b0;
    val_o <= 'b0;
  end else begin
    if (val) begin
      if (cambia) begin
        i_o <= q;
        q_o <= i_ant;
      end else begin
        i_o <= i_ant;
        q_o <= q;
      end
      val_o <= val;
    end else if (retrasa && val) begin
      i_o <= i_ant;
      q_o <= q;
      val_o <= val;
    end else if (!val && cambia) begin
      i_o <= q;
      q_o <= i_ant;
    end
  end
end

endmodule
