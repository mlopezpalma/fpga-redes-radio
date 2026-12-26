module fir_ts(
  input clk,
  input rst,
  input [WX-1:0] x,
  input x_val,
  output reg signed [WO-1:0] y,
  output y_val,
  output reg signed [WO-1:0] y_out,
  output y_val_out
);

parameter N = 31;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 35;
parameter WO = 16;
parameter SIMETRICO = -1; // valor nuevo, antisimétrico
parameter COEF_FILE = "fir_coef.hex";

reg signed [FRAC-1:0] acc;
reg signed [WA-1:0] linea;

initial begin
  if ($file_exist(COEF_FILE)) begin
    $readmemh(COEF_FILE, COEF);
  end else begin
    COEF = disena(N, FRAC);
  end
end

always @(posedge clk) begin
  if (rst) begin
    y <= '0;
    y_val <= '0;
    y_out <= '0;
    y_val_out <= '0;
  end else begin
    if (x_val) begin
      linea <= {x, linea[N-1:1]};
      acc <= 0;
      for (int i = 0; i < N; i++) begin
        acc <= acc + COEF[i] * linea[i];
      end
      y <= SIMETRICO ? ((acc >> FRAC) - (1 << (WO-1))) : ((acc >> FRAC) + (1 << (WO-1)));
      if (y < -(1 << (WO-1)) || y > (1 << (WO-1))-1) begin
        $display("Error: valor de y fuera de rango");
      end
    end
  end
end

assign y_out = y;
assign y_val_out = y_val;

function reg signed [WA-1:0] disena(int n, int frac);
  reg signed [WA-1:0] h;
  for (int i = 0; i < n; i++) begin
    if (i <= (n - 1) / 2) begin
      h[i] = $round(float(COEFSIGMA[n-1-i]) * (1 << frac));
    end else begin
      h[n-1-i] = -$round(float(COEFSIGMA[(n-1)/2-(i)])) * (1 << frac);
    end
  end
  return h;
endfunction

reg signed [WC-1:0] COEF[N];

initial begin
  if ($file_exist(COEF_FILE)) begin
    $readmemh(COEF_FILE, COEF);
  end else begin
    COEF = disena(N, FRAC);
  end
end

endmodule
