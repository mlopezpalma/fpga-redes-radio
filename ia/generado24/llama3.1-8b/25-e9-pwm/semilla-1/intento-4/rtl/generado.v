// Módulo para el DAC por PWM
module pwm #(parameter W = 8) (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg y
);

reg [W-1:0] contador;
reg [W-1:0] ciclo_trabajo;

always @(posedge clk)
begin
    if (rst)
        contador <= 0;
    else
        contador <= contador + 1;
end

assign ciclo_trabajo = x + (1 << (W - 1));

always @(posedge clk)
begin
    if (contador == ciclo_trabajo)
        y <= 1'b1;
    else
        y <= 1'b0;

    if (contador == 0)
        contador <= 0;
    else
        contador <= contador - 1;
end

// Módulo para el banco de pruebas
module banco (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg y.modelo
);

reg [W-1:0] modelo;

initial begin
    // Inicialización del modelo con una semilla fija
    $random_seed = 12345;
    for (int i = 0; i < 10000; i++)
        modelo[i] <= $urandom_range(-128, 127);
end

always @(posedge clk)
begin
    if (rst)
        y.modelo <= 1'b0;
    else
        y.modelo <= 1'b1;
end

// Módulo para la prueba de densidad media de unos
module prueba (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg passed
);

reg [31:0] cont_unos;
reg [31:0] cont_total;

initial begin
    // Inicialización del puerto x con una señal aleatoria
    $random_seed = 12345;
    for (int i = 0; i < 10000; i++)
        cont_unos[i] <= $urandom_range(-128, 127);
end

always @(posedge clk)
begin
    if (rst)
        cont_unos <= 32'd0;
    else
        cont_unos <= cont_unos + y.modelo;
end

initial begin
    // Inicialización del puerto x con una señal aleatoria
    $random_seed = 12345;
    for (int i = 0; i < 10000; i++)
        cont_total[i] <= $urandom_range(-128, 127);
end

always @(posedge clk)
begin
    if (rst)
        cont_total <= 32'd0;
    else
        cont_total <= cont_total + 1;
end

assign passed = ((cont_unos * 100 / cont_total) > 50);

// Instancia de los módulos
wire signed [W-1:0] x_in;

initial begin
    // Inicialización del puerto x con una señal aleatoria
    $random_seed = 12345;
    for (int i = 0; i < 10000; i++)
        x_in[i] <= $urandom_range(-128, 127);
end

// Instancia del módulo pwm
pwm pwm_inst (
    .clk(clk),
    .rst(rst),
    .x(x_in[W-1:0]),
    .y(y)
);

// Instancia del módulo banco
banco banco_inst (
    .clk(clk),
    .rst(rst),
    .x(x_in[W-1:0]),
    .y(y.modelo)
);

// Instancia del módulo prueba
prueba prueba_inst (
    .clk(clk),
    .rst(rst),
    .x(x_in[W-1:0]),
    .passed(passed)
);
