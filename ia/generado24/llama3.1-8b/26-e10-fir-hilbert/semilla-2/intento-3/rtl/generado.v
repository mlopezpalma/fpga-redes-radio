module fir_ts(
  input clk,
  input rst,
  input [WX-1:0] x,
  input x_val,
  output reg signed [WO-1:0] y,
  output wire y_val,
  output reg signed [WO-1:0] y_out,
  output wire y_val_out
);

parameter N = 31;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 35;
parameter WO = 16;
parameter SIMETRICO = -1; // valor nuevo, antisimétrico

reg signed [FRAC-1:0] acc;
reg signed [WA-1:0] linea;

initial begin
  if ($file_exist("fir_coef.hex")) begin
    $readmemh("fir_coef.hex", COEF);
  end else begin
    for (int i = 0; i < N; i++) begin
      COEF[i] = disena(N, FRAC)[i];
    end
  end
end

always @(posedge clk) begin
  if (rst) begin
    y <= '0;
    y_out <= '0;
  end else begin
    if (x_val) begin
      linea <= {x, linea[N-1:1]};
      acc <= 0;
      for (int i = 0; i < N; i++) begin
        acc <= acc + COEF[i] * linea[i];
      end
      y <= SIMETRICO ? ((acc >> FRAC) - (1 << (WO-1))) : ((acc >> FRAC) + (1 << (WO-1)));
    end
  end
end

function reg signed [WA-1:0] disena(int n, int frac);
  reg signed [WA-1:0] h;
  for (int i = 0; i < n; i++) begin
    if (i <= (n - 1) / 2) begin
      h[i] = $signed($cvt(wire, signed[WC-1:0], COEFSIGMA[n-1-i]));
    end else begin
      h[n-1-i] = -$signed($cvt(wire, signed[WC-1:0], COEFSIGMA[(n-1)/2-(i)]));
    end
  end
  return h;
endfunction

reg [WC-1:0] COEF[N];

initial begin
  if ($file_exist("fir_coef.hex")) begin
    $readmemh("fir_coef.hex", COEF);
  end else begin
    for (int i = 0; i < N; i++) begin
      COEF[i] = disena(N, FRAC)[i];
    end
  end
end

assign y_val = (y >= 0) ? 1'b1 : 1'b0;
assign y_out = y;

always_comb begin
  if ($file_exist("fir_coef.hex")) begin
    for (int i = 0; i < N; i++) begin
      COEF[i] = $signed($cvt(wire, signed[WC-1:0], COEFSIGMA[i]));
    end
  end else begin
    y_val_out = 1'b0;
  end
end

endmodule
