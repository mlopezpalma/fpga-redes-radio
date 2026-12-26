module tiempo_muerto #(
  parameter D = 50,
  parameter CW = 6
) (
  input clk,
  input rst,
  input [39:0] pwm,
  output reg alto,
  output reg bajo
);

reg [CW-1:0] contador;
reg [CW-1:0] pwm_ant;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    alto <= 0;
    bajo <= 0;
    contador <= 0;
  end else begin
    if (pwm != pwm_ant) begin
      alto <= 0;
      bajo <= 0;
      contador <= 0;
    end else if (contador == D-1) begin
      alto <= 0;
      bajo <= 0;
    end else begin
      contador <= contador + 1;
    end

    alto <= pwm && (contador < D);
    bajo <= ~pwm && (contador < D);

    pwm_ant <= pwm;
  end
end

reg [39:0] pwm_int;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    pwm_int <= 0;
  end else begin
    pwm_int <= pwm;
  end
end

assign alto = pwm_int && (contador < D);
assign bajo = ~pwm_int && (contador < D);

reg [CW-1:0] contador_temp;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    contador_temp <= 0;
  end else begin
    if (contador == D-1) begin
      alto <= 0;
      bajo <= 0;
      contador_temp <= 0;
    end else begin
      contador_temp <= contador + 1;
    end

    alto <= pwm_int && (contador_temp < D);
    bajo <= ~pwm_int && (contador_temp < D);

  end
end

endmodule
