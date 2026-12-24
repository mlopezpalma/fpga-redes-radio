module sincronizador #(
  parameter N = 2, // Número de biestables en el dominio B
  parameter D = 8  // Ancho del dato
) (
  input wire clk,      // Reloj del dominio A
  input wire rst,      // Reset síncrono del dominio A

  input wire [D-1:0] nivel_a,    // Nivel de señal en el dominio A
  output reg [D-1:0] registra_nivel_a,

  input wire pet_a,     // Petición de datos en el dominio A
  input wire envia_a,   // Señal de envío en el dominio A
  input wire ocupado_a, // Señal de ocupación en el dominio A

  input wire clk_b,      // Reloj del dominio B
  input wire rst_b,      // Reset síncrono del dominio B

  output reg [D-1:0] dato_a,    // Dato sincronizado en el dominio A
  output reg pulso_a,     // Señal de conmutación por pulso en el dominio A

  output wire [N*D-1:0] dato_b, // Datos sincronizados en el dominio B
  output wire pulso_b          // Señal de conmutación por pulso en el dominio B
);

// Síncronizador de nivel_a
reg [D-1:0] registro_nivel_a;
always @(posedge clk or posedge rst) begin
  if (rst) registro_nivel_a <= '0;
  else      registro_nivel_a <= nivel_a;
end

assign registra_nivel_a = registro_nivel_a;

// Síncronizador de pet_a
reg [D-1:0] registro_pet_a;
always @(posedge clk or posedge rst) begin
  if (rst) registro_pet_a <= '0;
  else      registro_pet_a <= pet_a;
end

assign dato_a = registro_pet_a ? envia_a ? nivel_a : '0 : '0;

// Detector de flanco de subida de pet_a
reg pulso_a_rst;
always @(posedge clk or posedge rst) begin
  if (rst) pulso_a_rst <= 1'b0;
  else      pulso_a_rst <= ~pulso_a_rst;
end

assign pulso_a = pulso_a_rst & pet_a;

// Reconocimiento sincronizado
reg ocupado_b;
always @(posedge clk or posedge rst) begin
  if (rst) ocupado_b <= '0;
  else      ocupado_b <= registro_pet_a & ~registro_nivel_a;
end

assign ocupado_a = ocupado_b;

// Síncronizadores de N biestables en el dominio B
reg [N*D-1:0] registros_b;
always @(posedge clk_b or posedge rst_b) begin
  if (rst_b) registros_b <= '0;
  else      registros_b <= dato_b;
end

// Detector de flanco de subida de pet_a en el dominio B
reg pulso_b_rst;
always @(posedge clk_b or posedge rst_b) begin
  if (rst_b) pulso_b_rst <= 1'b0;
  else      pulso_b_rst <= ~pulso_b_rst;
end

assign pulso_b = pulso_b_rst & pet_a;

// Captura de dato_b y valido_b
reg [D-1:0] registro_dato_b;
reg valido_b;
always @(posedge clk_b or posedge rst_b) begin
  if (rst_b) begin
    registro_dato_b <= '0;
    valido_b <= '0;
  end else begin
    if (~valido_b & pet_a) begin
      registro_dato_b <= dato_b[D-1:0];
      valido_b <= 1'b1;
    end else if (valido_b & ~pet_a) begin
      registro_dato_b <= '0;
      valido_b <= '0;
    end
  end
end

assign dato_b = registros_b[N*D-1:N*D-N*D];

// Reconocimiento sincronizado en el dominio B
reg reconocimiento_b;
always @(posedge clk_b or posedge rst_b) begin
  if (rst_b) reconocimiento_b <= '0;
  else      reconocimiento_b <= pet_a;
end

assign dato_b[N*D-1:N*D-N*D] = registro_dato_b;

// Reconocimiento sincronizado en el dominio A
reg reconocimiento;
always @(posedge clk or posedge rst) begin
  if (rst) reconocimiento <= '0;
  else      reconocimiento <= pet_a;
end

assign ocupado_a = reconocimiento & ~registro_nivel_a;

// Síncronizadores de N biestables en el dominio B
reg [N*D-1:0] registro_dato_b_b;
always @(posedge clk_b or posedge rst_b) begin
  if (rst_b) registro_dato_b_b <= '0;
  else      registro_dato_b_b <= dato_b[D-1:0];
end

assign dato_b = registro_dato_b_b;

// Síncronizador de nivel_a en el dominio B
reg [D-1:0] registro_nivel_a_b;
always @(posedge clk_b or posedge rst_b) begin
  if (rst_b) registro_nivel_a_b <= '0;
  else      registro_nivel_a_b <= nivel_a;
end

assign dato_b = registro_nivel_a_b;

endmodule
