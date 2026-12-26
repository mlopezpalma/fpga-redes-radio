module tiempo_muerto #(parameter D=50, parameter CW=6) (input clk, input rst, input pwm, output reg alto, output reg bajo);
  localparam T = 2**CW;
  reg [CW-1:0] cnt;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      alto <= 0;
      bajo <= 0;
      cnt <= 0;
    end else begin
      if (pwm == 1'b1 && cnt < D) begin
        alto <= 1;
        bajo <= 0;
        cnt <= cnt + 1;
      end else if (pwm == 1'b0 && cnt < D) begin
        bajo <= 1;
        alto <= 0;
        cnt <= cnt + 1;
      end else if (cnt == D) begin
        alto <= 0;
        bajo <= 0;
        cnt <= 0;
      end
    end
  end
endmodule
