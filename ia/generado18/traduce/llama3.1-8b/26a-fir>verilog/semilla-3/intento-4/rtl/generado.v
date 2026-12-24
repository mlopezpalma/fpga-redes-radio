module fir_ts (
  input clk,
  input rst,
  input [WX-1:0] x,
  input x_val,
  output signed [WO-1:0] y,
  output y_val
);

parameter N = 41;     // tomas
parameter WX = 16;    // bits de la entrada
parameter WC = 18;    // bits de los coeficientes
parameter FRAC = 17;  // bits fraccionarios de c
parameter WA = 34;    // bits de las sumas (cota L1)
parameter WO = 16;    // bits de la salida
parameter SIMETRICO = 1;      // 1: c(k) = c(N-1-k)
parameter COEF = "fir_coef.hex";

reg signed [WX-1:0] xr;
reg signed [WA-1:0] s[N];
reg signed [WA+WC-1:0] p[M];
reg v1, v2, v3;

initial begin
  $readmemh(COEF, coef);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    xr <= '0;
    for (int i = 0; i < N; i++) begin
      s[i] <= {WA{1'bz}};
    end
  end else begin
    xr <= x;

    for (int i = 0; i < M; i++) begin
      p[i] <= xr * coef[i];
    end

    for (int i = 0; i < N; i++) begin
      int j;
      if (i < M) begin
        j = i;
      end else begin
        j = N - 1 - i;
      end

      if (rst == 1'b1) begin
        s[i] <= {WA{1'bz}};
      end else if (v2 == 1'b1) begin
        s[i] <= s[i+1] + ajusta(p[j]);
      end
    end

    reg [WA+FRAC-1:0] r;
    r = shift_right({WA{1'bz}} + 2**(FRAC-1), FRAC);

    if (v3 == 1'b1) begin
      if (r > $signed(2**(WO-1) - 1)) begin
        y <= $signed(2**(WO-1) - 1);
      end else if (r < -$signed(2**(WO-1))) begin
        y <= $signed(-2**(WO-1));
      end else begin
        y <= r[WO-1:0];
      end
    end

    if (rst == 1'b1) begin
      v1 <= 1'bz;
      v2 <= 1'bz;
      v3 <= 1'bz;
      y_val <= 1'bz;
    end else begin
      v1 <= x_val;
      v2 <= v1;
      v3 <= v2;
      y_val <= v3;
    end
  end
end

function [WA-1:0] ajusta (input signed [WC+1:0] v);
  reg e;
  e = resize(v, WC + WA);
  ajusta = e[WA-1:0];
end

reg [WC-1:0] coef[M];

endmodule
