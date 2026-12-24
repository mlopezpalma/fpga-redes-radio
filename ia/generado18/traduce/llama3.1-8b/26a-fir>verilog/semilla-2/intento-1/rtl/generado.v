module fir_ts (
  input  clk,
  input  rst,
  input  [WX-1:0] x,
  input  x_val,
  output reg signed[WO-1:0] y,
  output reg y_val
);

parameter N = 41;     // tomas
parameter WX = 16;    // bits de la entrada
parameter WC = 18;    // bits de los coeficientes
parameter FRAC = 17;  // bits fraccionarios de c
parameter WA = 34;    // bits de las sumas (cota L1)
parameter WO = 16;    // bits de la salida
parameter SIMETRICO = 1;      // 1: c(k) = c(N-1-k)
parameter COEF = "fir_coef.hex";

// tipo coef_t es un arreglo de N elementos con signo y WC bits
typedef signed[WC-1:0] coef_t [N];

coef_t C;

// función ajusta para dejar los WA bits bajos
function ajusta (signed v);
  begin
    return {v[Wx+WA-1:WA], v[Wx-1:0]};
  end

endfunction

reg signed[XW-1:0] xr;
reg [M-1:0][WX+WC-1:0] p;
reg [N:0][WA-1:0] s;

parameter M = (N + 1) / 2 * SIMETRICO + N * (1 - SIMETRICO);

// función lee_coef para leer coeficientes de un archivo .hex
function coef_t lee_coef ();
  reg [4*((WC+3)/4)-1:0] v;
  begin
    $readmemh(COEF, C);
    return C;
  end

endfunction

initial begin
  // inicializar coeficientes con la función lee_coef
  C = lee_coef();
end

always @(posedge clk)
begin
  if (rst == '1')
  begin
    xr <= 0;
    p <= 0;
    s <= 0;
    y <= 0;
    y_val <= 0;
  end
  else
  begin
    // etapa 1: xr = x
    xr <= x;

    // etapa 2: calcular productos
    for (int i = 0; i < M; i++)
      p[i] <= xr * C[i];

    // etapa 3: calcular sumas
    reg int j;
    for (int k = 0; k < N; k++)
    begin
      j = k when (k < M) else (N - 1 - k);
      if (rst == '1')
        s[k] <= 0;
      else
        s[k] <= s[k+1] + ajusta(p[j]);
    end

    // etapa 4: calcular salida y valor de salida
    reg signed[WA-1:0] r;
    r = shift_right(resize(s[0], WA+1) + 2**(FRAC-1), FRAC);
    if (y_val == '1')
      y <= (r > 2**(WO-1)-1) ? 2**(WO-1)-1 : ((r < -2**(WO-1)) ? -2**(WO-1) : r);

    // actualizar valores de salida
    v1 <= x_val;
    v2 <= v1;
    v3 <= v2;
    y_val <= v3;
  end
end

reg v1, v2, v3;

endmodule
