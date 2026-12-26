module persistencia #(parameter K=3) (input clk, input rst, input val, input [1:0] clase, output reg val_sal, output reg alarma, output reg [1:0] tipo);
  reg [K-1:0] count;
  reg prev_clase;
  wire alarm_in = (clase != 0) & (count == K);

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      count <= 0;
      alarma <= 0;
      tipo <= 2'b00;
      val_sal <= 0;
    end else begin
      if (clase != prev_clase) begin
        count <= 1;
        prev_clase <= clase;
      end else if (count < K) begin
        count <= count + 1;
      end else if (alarm_in) begin
        alarma <= 1;
        tipo <= clase;
        val_sal <= 1;
      end else begin
        count <= 0;
        alarma <= 0;
        val_sal <= 0;
      end
    end
  end
endmodule
