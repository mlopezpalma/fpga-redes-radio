module suma_ventana(
  input  clk,
  input  rst,
  input  ent_val,
  input signed [W-1:0] x,
  output reg signed [W+$clog2(N)-1:0] y,
  output reg signed [W+$clog2(N)-1:0] sal_val
);

// Registros de desplazamiento y suma de ventana
reg [$clog2(N):0] d;
reg signed [W+$clog2(N)-1:0] suma;

always_ff @(posedge clk) begin
  if (rst) begin
    d <= 0;
    sal_val <= 0;
  end else if (ent_val) begin
    d <= d + 1;
    sal_val <= 1;
  end

  // Suma de ventana con ARQ = 2: árbol con un registro detrás de cada nivel
  if (ARQ == 2) begin
    for (int i = 0; i < $clog2(N); i++) begin
      if (d[$clog2(N)-1-i]) begin
        suma <= {suma[W+$clog2(N)-1:W+i], x[W-1:i]};
      end else begin
        suma <= {suma[W+$clog2(N)-1:W+i+1], x[W-1:i+1]};
      end
    end
  // Suma de ventana con ARQ = 1: árbol binario sin registros
  end else if (ARQ == 1) begin
    for (int i = 0; i < $clog2(N); i++) begin
      if (d[$clog2(N)-1-i]) begin
        suma <= {suma[W+$clog2(N)-1:W+i], x[W-1:i]};
      end else begin
        suma <= {suma[W+$clog2(N)-1:W+i+1], 0};
      end
    end
  // Suma de ventana con ARQ = 0: cadena de N-1 sumadores
  end else if (ARQ == 0) begin
    for (int i = 0; i < $clog2(N); i++) begin
      suma <= {suma[W+$clog2(N)-1:W+i], x[W-1:i]};
    end
  end

  // Registro de salida
  y <= suma;
end

// ARQ = 0: cadena de N-1 sumadores
if (ARQ == 0) begin
  for (int i = $clog2(N)-1; i >= 0; i--) begin
    assign sal_val = d[i] ? x[W-1:i] : suma[W+$clog2(N)-1:W+i];
  end
end

// ARQ = 1 o 2: árbol binario sin registros
else if (ARQ == 1 || ARQ == 2) begin
  assign sal_val = suma;
end

endmodule
