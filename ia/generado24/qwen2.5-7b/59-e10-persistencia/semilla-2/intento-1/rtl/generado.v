module persistencia #(parameter K=3) (input clk, input rst, input val, input [1:0] clase, output reg val_sal, output reg alarma, output reg [1:0] tipo);
  reg [K-1:0] n;
  reg prev_clase;
  reg alarm_state;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      n <= 0;
      prev_clase <= 0;
      alarma <= 0;
      tipo <= 2'b00;
      val_sal <= 0;
      alarm_state <= 0;
    end else begin
      if (val) begin
        if (classe != prev_clase) n <= 1;
        else n <= n + 1;
        prev_clase <= classe;
        if (n == K) begin
          if (classe != 0) begin
            alarma <= 1;
            tipo <= classe;
            alarm_state <= 1;
          end else if (alarm_state) begin
            alarma <= 0;
            val_sal <= 1;
            alarm_state <= 0;
          end
        end
      end else begin
        n <= 0;
        prev_clase <= 0;
        alarma <= 0;
        tipo <= 2'b00;
        val_sal <= 0;
      end
    end
  end
endmodule
