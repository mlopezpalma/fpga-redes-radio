module sincronizador #(parameter N = 2, D = 8) (
    input  wire clk,
    input  wire rst,
    input  wire [D-1:0] nivel_a,
    output reg [D-1:0] registra_nivel_a,

    input  wire clk_b,
    input  wire rst_b,
    output reg [D-1:0] dato_b
);

// Biestable de conmutación por pulso
reg [D-1:0] conmutacion_por_pulso;

always @(posedge clk) begin
    if (rst)
        conmutacion_por_pulso <= 0;
    else
        conmutacion_por_pulso <= ~conmutacion_por_pulso;
end

// Sincronizadores de N biestables
reg [D-1:0] reconocimiento_sincronizado;

always @(posedge clk) begin
    if (rst)
        reconocimiento_sincronizado <= 0;
    else
        reconocimiento_sincronizado <= nivel_a[D-1];
end

// Petición de dos fases
reg [D-1:0] peticion_dos_fases;

always @(posedge clk) begin
    if (rst)
        peticion_dos_fases <= 0;
    else
        peticion_dos_fases <= conmutacion_por_pulso;
end

// Dominio B
reg [(N*D)-1:0] reconocimiento_b;

always @(posedge clk_b) begin
    if (rst_b)
        reconocimiento_b <= 0;
    else
        reconocimiento_b <= nivel_a[D-1];
end

// Detector de flanco para pulso_b
reg [D-1:0] pulso_b_detectado;

always @(posedge clk_b) begin
    if (rst_b)
        pulso_b_detectado <= 0;
    else
        pulso_b_detectado <= ~pulso_b_detectado;
end

// Captura de dato_b y valido_b
reg [(N*D)-1:0] dato_b_capturado;

always @(posedge clk_b) begin
    if (rst_b)
        dato_b_capturado <= 0;
    else if (peticion_dos_fases && ~pulso_b_detectado)
        dato_b_capturado <= reconocimiento_b;
end

// Reconocimiento
reg [D-1:0] reconocimiento;

always @(posedge clk) begin
    if (rst)
        reconocimiento <= 0;
    else
        reconocimiento <= nivel_a[D-1];
end

// Ocupado_a
reg [(N*D)-1:0] ocupado_a;

initial begin
    occupado_a = 0;
end

always @(posedge clk) begin
    if (rst)
        occupado_a <= 0;
    else
        occupado_a <= reconocimiento_sincronizado ^ occupado_a;
end

// Salidas
assign registra_nivel_a = nivel_a;
assign dato_b = dato_b_capturado;

endmodule
