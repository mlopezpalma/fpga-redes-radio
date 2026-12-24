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

generate
case (ARQ)
  0:
    for (genvar i = N-2; i >= 0; i--) begin
      assign ventana[i] = x + ventana[i+1];
    end
  1:
    for (genvar i = N-1; i > 0; i--)
      begin
        assign ventana[i] = {x, ventana[i]}[i];
        assign suma = {ventana[i], ventana[i-1]};
      end
    assign ventana[N-1] = x;
    assign y = suma;
  default:
    for (genvar i = N-2; i >= 0; i--) begin
      assign ventana[i] = x + ventana[i+1];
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
    ventana <= '0;
  else if (ent_val)
    for (int i = 0; i < N; i++)
      ventana[i] <= (i == N-1 ? x : ventana[i+1]);
end

endmodule
