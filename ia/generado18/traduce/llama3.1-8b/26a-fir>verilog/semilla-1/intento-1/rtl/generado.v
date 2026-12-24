module fir_ts (
  input  logic clk,
  input  logic rst,
  input  signed [WX-1:0] x,
  input  logic x_val,
  output signed [WO-1:0] y,
  output logic y_val
);

parameter N = 41;     // tomas
parameter WX = 16;    // bits de la entrada
parameter WC = 18;    // bits de los coeficientes
parameter FRAC = 17;  // bits fraccionarios de c
parameter WA = 34;    // bits de las sumas (cota L1)
parameter WO = 16;    // bits de la salida
parameter SIMETRICO = 1;  // 1: c(k) = c(N-1-k)
parameter COEF = "fir_coef.hex";

reg signed [WX-1:0] xr;
reg signed [WA-1:0] s[N];
reg signed [WX+WC-1:0] p[M];
reg signed [WA:0] r;

logic v1, v2, v3;

initial begin
  $readmemh(COEF, coef);
end

always @(posedge clk)
begin
  if (rst == 1) begin
    xr <= 0;
    for (int i = 0; i < N; i++) begin
      s[i] <= {WA{1'b0}};
    end
    v1 <= 0;
    v2 <= 0;
    v3 <= 0;
    y_val <= 0;
  end else begin
    xr <= x;
    for (int k = 0; k < M; k++) begin
      p[k] <= xr * coef[k];
    end
    for (int k = 0; k < N; k++) begin
      int j = k;
      if (k >= M) j = N - 1 - k;
      s[k] <= s[k+1] + ajusta(p[j]);
    end
    r <= shift_right(resize(s[0], WA+1) + 2**(FRAC-1), FRAC);
    if (v3 == 1) begin
      if (r > 2**(WO-1) - 1) begin
        y <= {WO{1'b0}};
      end else if (r < -2**(WO-1)) begin
        y <= {-2**(WO-1){WO{1'b0}}};
      end else begin
        y <= r[WO-1:0];
      end
    end
    v1 <= x_val;
    v2 <= v1;
    v3 <= v2;
    y_val <= v3;
  end
end

function ajusta (signed [WA+1:0] v);
  return {WA{v[WA-1]}};
endfunction

parameter M = ((N + 1) / 2 * SIMETRICO + N * (1 - SIMETRICO));

parameter coef [M-1:0] [WC-1:0];

initial begin
  $readmemh(COEF, coef);
end

endmodule
