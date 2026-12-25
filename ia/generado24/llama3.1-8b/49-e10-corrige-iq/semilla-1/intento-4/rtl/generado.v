module corrige_iq (
  input  wire clk,
  input  wire rst,
  input  wire cambia,
  input  wire retrasa,
  input  signed [11:0] i,
  input  signed [11:0] q,

  output reg signed [11:0] i_o,
  output reg signed [11:0] q_o
);

reg signed [11:0] i_ant;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    i_ant <= 'd0;
  end else begin
    if (retrasa && ~cambia) begin
      i_ant <= i;
    end
  end
end

always @(posedge clk or posedge rst) begin
  if (rst) begin
    i_o <= 'd0;
    q_o <= 'd0;
  end else begin
    if (cambia) begin
      i_o <= q;
      q_o <= i_ant;
    end else begin
      i_o <= i_ant;
      q_o <= q;
    end
  end
end

endmodule
