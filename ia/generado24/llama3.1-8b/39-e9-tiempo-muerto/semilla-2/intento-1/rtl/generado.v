module tiempo_muerto #(
  parameter D = 50,
  parameter CW = 6
) (
  input clk,
  input rst,
  input [39:0] pwm,
  output alto,
  output bajo
);

reg [CW-1:0] contador;
reg [CW-1:0] pwm_ant;
reg alto_int, bajo_int;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    alto_int <= 0;
    bajo_int <= 0;
  end else begin
    if (pwm != pwm_ant) begin
      contador <= 0;
    end else if (contador == D-1) begin
      alto_int <= 1'b0;
      bajo_int <= 1'b0;
    end else begin
      contador <= contador + 1;
    end

    alto <= alto_int & (contador < D);
    bajo <= bajo_int & (contador < D);

    pwm_ant <= pwm;
  end
end

always @(posedge clk or posedge rst) begin
  if (rst) begin
    contador <= 0;
  end else if (pwm != pwm_ant) begin
    contador <= 0;
  end
end

assign alto_int = alto & ~bajo_int;
assign bajo_int = bajo & ~alto_int;

endmodule
