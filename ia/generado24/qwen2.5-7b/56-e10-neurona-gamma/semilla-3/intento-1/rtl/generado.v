module neurona_gamma #(parameter N=16, parameter BT=10)
  (input clk, rst, ent_val, pri, ult, x[N-1:0], w[N-1:0], umbral[BT-1:0], neg,
   output reg val_sal, h, count[BT-1:0]);
  
  reg [N-1:0] pc;
  wire [N-1:0] masked_xnor;
  assign masked_xnor = x ^ w;

  always @(posedge clk) begin
    if (rst) begin
      pc <= 0;
      count <= '0;
      val_sal <= 0;
      h <= 0;
    end else if (ent_val) begin
      pc <= {pc[N-2:0], masked_xnor[0]};
      count <= count + (pc == 1);
    end
  end

  always @(posedge clk) begin
    if (!rst && ent_val && ult) begin
      val_sal <= (neg ? (count < umbral) : (count >= umbral));
      h <= val_sal;
    end
  end

endmodule
