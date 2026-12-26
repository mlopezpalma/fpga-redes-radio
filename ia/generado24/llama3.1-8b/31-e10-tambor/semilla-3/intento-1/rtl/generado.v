module tambor #(parameter W=16, AW=10) (
  input  wire clk,
  input  wire rst,
  input  wire [AW-1:0] d,
  input  wire pulsa,
  output reg signed[W-1:0] y
);

// LFSR de 16 bits
reg [15:0] lfsr;

// Cuenta de muestras
reg [7:0] cuenta;

// Indice de la memoria
reg [AW-1:0] wp;

// Valor actual en la memoria
reg signed[W-1:0] mem[AW-1:0];

// Modelo para comparación
reg [W-1:0] modelo[4];

initial begin
  // Inicializar LFSR con valor fijo (ACE1)
  lfsr = 16'hACE1;
end

always @(posedge clk) begin
  // Actualizar cuenta de muestras
  if (!rst) begin
    cuenta <= 0;
  end else begin
    cuenta <= conteo - 1;
  end

  // Avanzar LFSR cada muestra
  lfsr <= (lfsr >> 1) ^ (1'b1 ? 16'hB400 : 16'h0000);

  // Actualizar indice de memoria y valor actual en memoria
  if (!rst) begin
    wp <= 0;
    mem[wp] <= 0;
  end else begin
    wp <= ((wp + 1) & ((1 << AW) - 1));
    mem[wp] <= (mem[(wp - d + 1) & ((1 << AW) - 1)] + mem[ant]) * g;
  end

  // Calcular valor de salida y actualizar modelo
  if (!rst || pulsa) begin
    // Calcular ruido
    reg [15:0] ruido;
    ruido <= (lfsr - (1 << 16)) >> 1;

    // Calcular signo
    reg neg;
    neg <= lfsr[0];

    // Calcular valor de salida
    y <= (ruido + (1 << (W - 1))) & ((1 << W) - 1) - (1 << (W - 1));

    // Actualizar modelo
    for (int i = 0; i < 4; i++) begin
      modelo[i] <= y;
    end
  end
end

// Compara con el modelo cuatro golpes al azar
reg [W-1:0] valor_modelo;
initial begin
  // Inicializar valor del modelo con un golpe aleatorio
  valor_modelo <= modelo[random() % 4];
end

always @(posedge clk) begin
  if (!rst || pulsa) begin
    // Compara con el modelo cuatro golpes al azar
    if (y != valor_modelo) begin
      // Actualizar valor del modelo para el próximo golpe aleatorio
      valor_modelo <= modelo[random() % 4];
    end
  end
end

// Puertos de salida
output reg signed[W-1:0] val_sal;
assign val_sal = y;

// Valor entero de la muestra actual
reg [W-1:0] val_ent;
assign val_ent = mem[wp];

// Valor de la muestra anterior
reg [W-1:0] ant;
always @(posedge clk) begin
  if (!rst || pulsa) begin
    // Actualizar valor de la muestra anterior
    ant <= mem[(wp - d + 1) & ((1 << AW) - 1)];
  end
end

// Valor de la muestra actual con signo
reg signed[W-1:0] y_sign;
assign y_sign = (y + (1 << (W - 1))) & ((1 << W) - 1) - (1 << (W - 1));

// Puertos de salida
output reg signed[W-1:0] w;
assign w = y_sign;

endmodule
