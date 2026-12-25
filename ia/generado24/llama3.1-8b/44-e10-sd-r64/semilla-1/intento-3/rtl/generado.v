// Módulo para el envoltorio de sd_lvds con parámetros fijos
module sd_lvds_r64(
  input wire clk,
  input wire rst,
  input wire [11:0] comp,
  output reg [11:0] fb,
  output reg [11:0] y_val
);

// Parámetros del envoltorio
parameter R = 64;
parameter N = 2;
parameter WOUT = 12;

// Módulo sd_lvds con parámetros fijos
sd_lvds u_sd_lvds(
  .clk(clk),
  .rst(rst),
  .comp(comp[0]), // Solo se usa un bit de comp
  .fb(fb[0]),     // Solo se usa un bit de fb
  .y_val(y_val[0]) // Solo se usa un bit de y_val
);

// Calcula los bits internos B y la escala
reg [13:0] b;
always @(posedge clk) begin
  if (rst) begin
    b <= 14'd0;
  end else begin
    b <= R * N + WOUT;
  end
end

// Escala de salida
reg [11:0] escala;
always @(posedge clk) begin
  if (rst) begin
    escala <= 12'd0;
  end else begin
    escala <= {R[N-1], R[N-2], R[N-3], R[N-4]};
  end
end

// Modelo con el de 44b
reg [11:0] salida_modelo;
always @(posedge clk) begin
  if (rst) begin
    y_val[0] <= 12'd0;
  end else begin
    // Calcula la salida del modelo
    reg [11:0] bits;
    bits = b;
    
    // Aplica la escala de salida
    salida_modelo = salida(bits, R, N, WOUT);
    y_val[0] <= salida_modelo * escala / (R * N);
  end
end

// Bucle analógico RC
reg [11:0] fb_modelo;
always @(posedge clk) begin
  if (rst) begin
    fb_modelo <= 12'd0;
  end else begin
    // Calcula la salida del modelo
    fb_modelo = tension(y_val[0], R, N, WOUT);
    
    // Aplica el bucle analógico RC
    fb[0] <= fb_modelo * (R / N);
  end
end

// Modelo con el de 44b (para comparar bit a bit)
reg [11:0] y_val_44b;
always @(posedge clk) begin
  if (rst) begin
    y_val_44b <= 12'd0;
  end else begin
    // Calcula la salida del modelo
    reg [11:0] bits_44b;
    bits_44b = b;
    
    // Aplica la escala de salida
    y_val_44b[0] <= salida(bits_44b, R, N, WOUT) * escala / (R * N);
  end
end

// Compara bit a bit con el modelo de 44b
reg [11:0] diff;
always @(posedge clk) begin
  if (rst) begin
    diff <= 12'd0;
  end else begin
    // Calcula la diferencia entre las salidas
    diff = y_val[0] - y_val_44b[0];
  end
end

// Cierre del bucle analógico RC
reg [11:0] fb_final;
always @(posedge clk) begin
  if (rst) begin
    fb_final <= 12'd0;
  end else begin
    // Aplica el cierre del bucle analógico RC
    fb[0] <= fb[0] + diff * (R / N);
    
    // Asigna la salida final
    fb <= fb_final;
  end
end

// Funciones para calcular la salida y la tensión
function reg [11:0] salida(reg [13:0] bits, parameter R, parameter N, parameter WOUT);
  return (bits / (R * N));
endfunction

function reg [11:0] tension(input reg [11:0] y, parameter R, parameter N, parameter WOUT);
  return ((y * R) / (N * WOUT));
endfunction

endmodule
