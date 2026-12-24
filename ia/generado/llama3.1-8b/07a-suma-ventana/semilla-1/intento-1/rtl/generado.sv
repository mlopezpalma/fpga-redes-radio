module suma_ventana #(
  parameter int W = 12, N = 8, ARQ = 2
) (
  input logic clk,
  input logic rst,
  input logic ent_val,
  input signed [W-1:0] x,
  output logic sal_val,
  output signed [$clog2(N)+W-1:$clog2(N)-1] y
);

// Registro de desplazamiento de N muestras
reg signed [N-1:0] ventana [ARQ == 0 ? N-1 : 1];

// ARQ = 0: cadena de sumadores
if (ARQ == 0) begin
  // Sumador de cada muestra
  for (genvar i = 0; i < N-1; i++) begin
    reg signed [W+i:0] suma;
    always_ff @(posedge clk or posedge rst) begin
      if (rst) begin
        suma <= 0;
      end else if (ent_val) begin
        // Suma de la muestra actual y las anteriores
        suma <= x + ventana[i];
      end
    end
    // Registro de salida
    always_ff @(posedge clk or posedge rst) begin
      if (rst) begin
        y <= 0;
      end else if (ent_val) begin
        // Suma del registro actual y los anteriores
        y <= suma + {N-1{i}, ventana[N-2]};
      end
    end
  end
end

// ARQ = 1: árbol binario sin registros
else if (ARQ == 1) begin
  // Nivel 0: sumador de cada muestra
  reg signed [W:0] suma_0;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      suma_0 <= 0;
    end else if (ent_val) begin
      // Suma de la muestra actual y las anteriores
      suma_0 <= x + ventana[0];
    end
  end
  // Nivel 1: sumador de los resultados del nivel 0
  reg signed [W+1:0] suma_1;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      suma_1 <= 0;
    end else if (ent_val) begin
      // Suma de los resultados del nivel 0 y las anteriores
      suma_1 <= {1{suma_0}} + ventana[1];
    end
  end
  // Nivel i: sumador de los resultados del nivel anterior
  for (genvar i = 2; i < N-1; i++) begin
    reg signed [W+i:0] suma_i;
    always_ff @(posedge clk or posedge rst) begin
      if (rst) begin
        suma_i <= 0;
      end else if (ent_val) begin
        // Suma de los resultados del nivel anterior y las anteriores
        suma_i <= {i-1{suma_0}} + ventana[i];
      end
    end
  end
  // Nivel N-1: registro de salida
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      y <= 0;
    end else if (ent_val) begin
      // Suma del registro actual y las anteriores
      y <= {N-2{suma_0}} + ventana[N-1];
    end
  end
end

// ARQ = 2: árbol con un registro detrás de cada nivel
else if (ARQ == 2) begin
  // Nivel 0: sumador de cada muestra
  reg signed [W:0] suma_0;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      suma_0 <= 0;
    end else if (ent_val) begin
      // Suma de la muestra actual y las anteriores
      suma_0 <= x + ventana[0];
    end
  end
  // Nivel 1: sumador de los resultados del nivel 0
  reg signed [W+1:0] suma_1;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      suma_1 <= 0;
    end else if (ent_val) begin
      // Suma de los resultados del nivel 0 y las anteriores
      suma_1 <= {1{suma_0}} + ventana[1];
    end
  end
  // Nivel i: sumador de los resultados del nivel anterior
  for (genvar i = 2; i < N-1; i++) begin
    reg signed [W+i:0] suma_i;
    always_ff @(posedge clk or posedge rst) begin
      if (rst) begin
        suma_i <= 0;
      end else if (ent_val) begin
        // Suma de los resultados del nivel anterior y las anteriores
        suma_i <= {i-1{suma_0}} + ventana[i];
      end
    end
  end
  // Nivel N-1: sumador de los resultados del nivel anterior
  reg signed [W+N-2:0] suma_N;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      suma_N <= 0;
    end else if (ent_val) begin
      // Suma de los resultados del nivel anterior y las anteriores
      suma_N <= {N-2{suma_0}} + ventana[N-1];
    end
  end
  // Nivel N: registro de salida
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      y <= 0;
    end else if (ent_val) begin
      // Suma del registro actual y las anteriores
      y <= suma_N + {N-1{suma_0}};
    end
  end
end

// Registro de desplazamiento de N muestras
always_ff @(posedge clk or posedge rst) begin
  if (rst) begin
    for (genvar i = 0; i < N; i++) begin
      ventana[i] <= 0;
    end
  end else if (ent_val) begin
    // Avanzar el registro de desplazamiento
    for (genvar i = N-1; i > 0; i--) begin
      ventana[i] <= ventana[i-1];
    end
    ventana[0] <= x;
  end
end

// Salida del árbol
always_ff @(posedge clk or posedge rst) begin
  if (rst) begin
    sal_val <= 0;
  end else if (ent_val) begin
    // La salida está disponible cuando el registro de desplazamiento ha avanzado N-1 muestras
    sal_val <= 1;
  end
end

endmodule
