module kalman(
    input  wire clk,
    input  wire rst,

    // Entradas
    input  [15:0] w,         // Giróscopo (LSB)
    input  [47:16] z,        // Ángulo del acelerómetro (pasos)

    // Salidas
    output reg [31:0] theta,   // Ángulo estimado (32 bits)
    output reg [31:0] sesgo,   // Sesgo estimado en Q16.16 (32 bits)
    output wire anom,         // Anomalía (1 si y²·2^16 > GAMMA·S o y fuera de 25 bits)
    output reg [23:0] k0      // Innovación del ángulo

);

// Parámetros
localparam FS = 16;          // Bits fraccionarios en el giróscopo (θ en pasos, b en LSB del giróscopo)
localparam FP = 16;          // Bits fraccionarios en P (pasos²), en WP = 48 bits con signo
localparam WP = 48;          // Bits del registro de P (pasos²)
localparam KB = 24;          // Bits de magnitud de K0 y K1
localparam SK = 4;           // Bits fraccionarios de K1

// Estados
reg [47:16] p00, p01, p11;   // Incertidumbre del ángulo (pasos²)
reg [15:0] thp, b;          // Ángulo y sesgo estimados en pasos y LSB del giróscopo

// Parámetros fijos
localparam Q00 = 43 << FP;   // Pasos² por muestra (ruido del giróscopo)
localparam Q11 = 1024 << FP; // En unidades de P (2^-FP pasos²): paseo aleatorio del sesgo (2^-6 LSB²)
localparam R = 9_000_000 << FP; // Pasos² (ruido del ángulo del acelerómetro)
localparam P0 = 1 << 28;     // Pasos²: incertidumbre inicial del ángulo
localparam PB0 = 1 << 22;    // LSB²: incertidumbre inicial del sesgo

// Parámetros fijos para la prueba de anomalía
localparam WY = 25;          // Bits del factor y del producto y·y de la prueba de anomalía
localparam GAMMA = 16;       // Umbral de y²/S: 4 desviaciones típicas
localparam NREJ = 10;        // Como máximo, 10 medidas rechazadas seguidas

// Máquina de estados
always @(posedge clk) begin
    if (rst)
        thp <= 0;
    else begin
        // Predicción
        p00 <= p00 - 2 * p01 + p11 + Q00;
        p01 <= p01 - p11;
        p11 <= p11 + Q11;

        // Innovación
        let y = z - thp;
        let s = p00 + R;
        let yi = y >> FS;
        let sat = ~(-1 << (WY - 1)) <= yi && yi < 1 << (WY - 1);
        let anom = sat || ((yi * yi) << FP) > GAMMA * s;

        // Corrección
        if (~anom && nrech < NREJ)
            begin
                thp <= thp;
                p00 <= p00;
                p01 <= p01;
                p11 <= p11;
            end
        else begin
            k0 <= divide(p00, s, KB);
            let a = abs(p01);
            let k1m = (1 << KB) - 1 if a >= s else min(divide(a, s, KB + SK), (1 << KB) - 1);
            k1 <= ~k1m if p01 < 0 else k1m;
            thp <= thp + red(y * k0, KB);
            b <= b + red(y * k1, KB + SK);
            p00 <= p00 - red(k0 * p00, KB);
            p01 <= p01 - red(k0 * p01, KB);
            p11 <= p11 - red(k1 * p01, KB + SK);
        end

        // Contador de rechazos
        if (~anom && nrech < NREJ)
            begin
                nrech <= 0;
            end
        else begin
            nrech <= nrech + 1;
        end
    end
end

// Redondeo y ajuste
function integer red(input [47:16] v, input [8:0] s);
    return (v + (1 << (s - 1))) >> s if (s > 0) else v;
endfunction

function integer divide(input [47:16] n, input [47:16] d, output [KB-1:0] bits);
    let q = 0;
    for (i = 0; i < bits; i++)
        begin
            n = n << 1;
            q = q << 1;
            if (n >= d)
                begin
                    n = n - d;
                    q = q + 1;
                end
        end
    divide <= q;
endfunction

// Salidas
reg [31:0] theta_reg;

initial begin
    nrech <= 0;
end

always @(posedge clk) begin
    if (~rst)
        begin
            theta <= thp >> FS;
            sesgo <= b;
            k0 <= divide(p00, p00 + R, KB);
        end
end

function integer red(input [47:16] v, input [8:0] s);
    return (v + (1 << (s - 1))) >> s if (s > 0) else v;
endfunction

endmodule
