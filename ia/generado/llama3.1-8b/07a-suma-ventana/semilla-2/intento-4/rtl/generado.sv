module suma_ventana(
  input  clk,
  input  rst,
  input  ent_val,
  input signed [W-1:0] x,
  output reg signed [$clog2(N)+W-1:$clog2(N)] y,
  output reg sal_val
);

// Registros de desplazamiento y suma de ventana
reg [$clog2(N):0] d;
reg signed [$clog2(N)+W-1:$clog2(N)] suma;

parameter W = 12;
parameter N = 8;
parameter ARQ = 2;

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
    integer i;
    for (i = 0; i < $clog2(N); i++) begin
      if (d[$clog2(N)-1-i]) begin
        suma <= {suma[$clog2(N)+W-1:$clog2(N)+i], x[W-1:i]};
      end else begin
        suma <= {suma[$clog2(N)+W-1:$clog2(N)+i+1], x[W-1:i+1]};
      end
    end
  // Suma de ventana con ARQ = 1: árbol binario sin registros
  end else if (ARQ == 1) begin
    integer i;
    for (i = 0; i < $clog2(N); i++) begin
      if (d[$clog2(N)-1-i]) begin
        suma <= {suma[$clog2(N)+W-1:$clog2(N)+i], x[W-1:i]};
      end else begin
        suma <= {suma[$clog2(N)+W-1:$clog2(N)+i+1], 0};
      end
    end
  // Suma de ventana con ARQ = 0: cadena de N-1 sumadores
  end else if (ARQ == 0) begin
    integer i;
    for (i = 0; i < $clog2(N); i++) begin
      suma <= {suma[$clog2(N)+W-1:$clog2(N)+i], x[W-1:i]};
    end
  end

  // Registro de salida
  y <= suma;
end

// ARQ = 0, 1 o 2: sal_val es el último valor calculado (y no hay asignación explícita)
always_ff @(posedge clk) begin
  if (rst || !ent_val) begin
    sal_val <= 0;
  end else if (sal_val == 1) begin
    sal_val <= 1;
  end
end

endmodule
