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
reg [(N*D)-1:0] ocupado_a;

always @(posedge clk) begin
    if (rst)
        reconocimiento_sincronizado <= 0;
    else
        reconocimiento_sincronizado <= nivel_a[D-1];
end

genvar i;
generate
for (i = 0; i < N; i++) begin
    assign ocupado_a[(i*D)+:D] = reconocimiento_sincronizado ^ ocupado_a[(i*D)+:D];
end
endgenerate

// Petición de dos fases
reg [D-1:0] peticion_dos_fases;
reg [D-1:0] envia_a;

always @(posedge clk) begin
    if (rst)
        envia_a <= 0;
    else
        envia_a <= conmutacion_por_pulso;
end

assign ocupado_a = ocupado_a ^ reconocimiento_sincronizado;

// Dominio B
reg [D-1:0] peticion_b;
reg [D-1:0] dato_b_valido;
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

assign dato_b_valido = dato_b_capturado != 0;

// Reconocimiento
reg [D-1:0] reconocimiento;

always @(posedge clk) begin
    if (rst)
        reconocimiento <= 0;
    else
        reconocimiento <= nivel_a[D-1];
end

assign reconocimiento = reconocimiento_b;

// Ocupado_a
assign ocupado_a = ocupado_a ^ reconocimiento_sincronizado;

// Salidas
assign registra_nivel_a = nivel_a;
assign dato_b = dato_b_capturado;
endmodule
