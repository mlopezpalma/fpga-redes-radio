module suma_ventana #(
  parameter int W = 12,
  parameter int N = 8,
  parameter int ARQ = 2
) (
  input  clk,
  input  rst,
  input  ent_val,
  input signed [W-1:0] x,
  output reg signed [$clog2(N)+W-1:$clog2(N)-1] y,
  output sal_val
);

reg signed [$clog2(N)+W-1:$clog2(N)-1] ventana[N];
reg signed [$clog2(N)+W-1:$clog2(N)-1] suma;
reg [$clog2(N):$clog2(N)] desplazamiento;

always_ff @(posedge clk) begin
  if (rst)
    desplazamiento <= 0;
  else if (ent_val)
    desplazamiento <= desplazamiento + 1;
end

case (ARQ)
  0:
    for (genvar i = N-2; i >= 0; i--)
      begin
        assign ventana[i] = x + ventana[i+1];
      end
  1:
    begin
      reg signed [$clog2(N)+W-1:$clog2(N)-1] temp;
      for (genvar i = N-1; i > 0; i--)
        begin
          temp <= {x, ventana[i]}[i];
          ventana[i] <= temp + ventana[i-1];
        end
      ventana[N-1] <= x;
    end
  default:
    begin
      reg signed [$clog2(N)+W-1:$clog2(N)-1] temp;
      for (genvar i = N-2; i >= 0; i--)
        begin
          temp <= x + ventana[i+1];
          ventana[i] <= temp;
        end
    end
endcase

always_ff @(posedge clk) begin
  if (rst)
    y <= 0;
  else if (ent_val && desplazamiento == N-1)
    y <= x + ventana[desplazamiento];
end

assign sal_val = ent_val && desplazamiento == N-1;

always_ff @(posedge clk) begin
  if (rst)
    for (int i = 0; i < N; i++)
      ventana[i] <= '0;
  else if (ent_val)
    for (int i = 0; i < N; i++)
      ventana[i] <= (i == N-1 ? x : ventana[i+1]);
end

endmodule
