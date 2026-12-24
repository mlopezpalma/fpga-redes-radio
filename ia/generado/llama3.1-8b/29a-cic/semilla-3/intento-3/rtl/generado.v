module cic_dec(
  input clk,
  input rst,
  input [WIN-1:0] x, // entrada con signo de WIN bits
  input x_val,        // habilita la cuenta de muestras válidas
  output reg [WOUT-1:0] y, // salida con signo de WOUT bits
  output reg y_val         // habilita la salida
);

reg [B-1:0] ig_j; // registro de los integradores segmentados
reg [$clog2(R*M)-1:0] cnt; // cuenta de muestras válidas
reg [$clog2(R*M):0][M-1:0] dl[M]; // peines de retardo M a la tasa baja

parameter R = 16;
parameter N = 4;
parameter M = 1;
parameter WIN = 16;
parameter WOUT = 16;

localparam B = WIN + N * $clog2(R*M);

always @(posedge clk)
begin
  if (rst)
    begin
      ig_j <= 0;
      cnt <= 0;
      for (int i=0; i<M; i++)
        dl[i] <= {{R*M{1'b0}}};
      y_val <= 0;
      y <= {WOUT{1'b0}};
    end
  else
    begin
      if (x_val)
        begin
          cnt <= (cnt + 1);
          for (int j = N-1; j >= 0; j--)
            dl[N+j] <= {{R*M{ig_j}}};
          ig_j <= x;
        end
      else if (cnt == R)
        begin
          y_val <= 1;
          cnt <= 0;
          y <= {y[WOUT-2:0], dl[N][M-1]};
          for (int j = N; j > 0; j--)
            begin
              int v = dl[j][M-1];
              for (int k = M-1; k >= 0; k--)
                dl[j] <= {dl[j][k+1], ~v};
            end
        end
    end
end

parameter LATENCIA = N + 2;

initial
begin
  // inicialización de los registros
  ig_j <= 0;
  cnt <= 0;
  for (int i=0; i<M; i++)
    dl[i] <= {{R*M{1'b0}}};
  y_val <= 0;
  y <= {WOUT{1'b0}};
end

endmodule
