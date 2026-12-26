module ultrasonidos #(parameter T_DISP=270, PERIODO=1620000, TMAX=675000, M=6659, S=20) (
  input clk,
  input rst,
  output eco,
  output reg disparo,
  output reg val_sal,
  output [15:0] dist_mm
);

reg [S-1:0] cuenta;
reg [S-1:0] echo;
reg [S-1:0] echo_sinc;

reg [15:0] valor_distancia;

always @(posedge clk) begin
  if (rst)
    disparo <= 0;
  else if (disparo == T_DISP) begin
    disparo <= 0;
    echo <= 0;
  end
  else if (echo == M-1 && cuenta < TMAX) begin
    valor_distancia <= (cuenta * M >> S);
    val_sal <= 1;
    disparo <= 0;
    echo_sinc <= 1;
  end
end

always @(posedge clk) begin
  if (rst)
    echo_sinc <= 0;
  else if (echo == M-1) begin
    cuenta <= cuenta + 1;
  end
  else begin
    cuenta <= 0;
  end
  if (cuenta == TMAX || echo_sinc == 0)
    valor_distancia <= 16'hFFFF;
end

always @(posedge clk) begin
  if (rst)
    disparo <= 0;
  else if (!(disparo && echo)) begin
    disparo <= 1;
  end
end

always @(posedge clk) begin
  if (rst)
    val_sal <= 0;
  else if (echo == M-1)
    val_sal <= 0;
end

assign dist_mm = valor_distancia;

// Modelo de la ecuación del modelo.py
parameter C = 331 * (1 + 20/273);
parameter F_CLK = 27_000_000;

initial begin
  $display("c = %.2f m/s, M = %d, T_DISP = %d, PERIODO = %d, TMAX = %d", C, (C*1000/(2*F_CLK)<<(S-1)), T_DISP, PERIODO, TMAX);
end

initial begin
  $dumpfile("ultrasonidos.vcd");
  $dumpvars(0, ultrasonidos);
end

endmodule
