// Módulo Kalman de dos estados: ángulo y sesgo del giróscopo
module kalman (
    input  clk,
    input  rst,
    input  val_ent,
    output reg val_sal,
    output reg [31:0] theta,          // θ en pasos, 32 bits
    output reg [31:16] sesgo,         // b en LSB del giróscopo, Q16.16 (32 bits)
    output reg anom,          // anomalía: sí o no
    output reg [23:0] k0              // K0 = P00⁻/S, sin signo, KB bits de magnitud y KB + SK fraccionarios
);

// Parámetros
parameter WP = 48;           // pasos² en WP bits con signo (FP bits fraccionarios)
parameter Q00 = 43;          // pasos² por muestra: ruido del giróscopo
parameter Q11 = 1024;        // en unidades de P: paseo aleatorio del sesgo (2^-6 LSB²)
parameter R = 9_000_000;     // pasos²: ruido del ángulo del acelerómetro
parameter P0 = 1 << 28;      // pasos²: incertidumbre inicial del ángulo
parameter PB0 = 1 << 22;     // LSB²: incertidumbre inicial del sesgo
parameter KB, SK;            // bits de magnitud y fraccionarios de K0
parameter GAMMA = 16;        // umbral de y²/S (4 desviaciones típicas)
parameter NREJ = 10;         // como mucho, 10 medidas rechazadas seguidas

// Registros
reg [WP-1:0] p00, p01, p11; // P en WP bits con signo (FP bits fraccionarios)
reg [KB+SK-1:0] k0k, k1;     // K0 y K1 en KB + SK bits de magnitud y KB + SK fraccionarios
reg [48-1:0] thp, b;         // θ⁻ y b⁻ en 48 bits con signo (FS bits fraccionarios)
reg [WP-1:0] p00n, p01n, p11n;// productos de la predicción
reg [KB+SK-1:0] kn;          // producto de la innovación

// Inicialización
initial begin
    theta = 32'b0;
    sesgo = 32'b0;
    k0k = KB'b0;
end

always @ (posedge clk or posedge rst) begin
    if (rst)
        begin
            p00 <= P0 << WP[WP-1];
            p01 <= PB0 << WP[WP-1];
            p11 <= Q11 << WP[WP-1];
            thp <= 48'b0;
            b <= 48'b0;
            k0k <= KB'b0;
        end
    else if (val_ent) begin
        // Predicción
        p00n = p00 - 2 * p01 + p11 + Q00 << WP[WP-1];
        p01n = p01 - p11 << WP[WP-1];
        p11n = p11 + Q11 << WP[WP-1];

        // Innovación
        thp = (th + (w << 16) - b);
        y = (z << 16) - thp;
        s = p00n + R;

        // Anomalía
        anom = ((y * y) >> 16) > GAMMA * s || (y < -(1 << 24)) || (y >= 1 << 24);

        // Corrección
        k0k = divide(p00n, s, KB);
        kn = divide(p01n, s, KB + SK);
        k1 = -kn if (p01 < 0) else kn;

        // Actualización
        th <= thp + ((k0k * y) >> 16);
        b <= b + ((k1 * y) >> 16);
        p00 <= p00n - ((k0k * p00n) >> 16);
        p01 <= p01n - ((k0k * p01n) >> 16);
        p11 <= p11n - ((kn * p01n) >> 16);

        // Saturación
        theta = th[31:0];
        sesgo = {b[31:16], 16'b0};
        k0 <= k0k;
    end

    val_sal <= anom || (k0 != k0k);
end

// Funciones auxiliares
function reg [KB-1:0] divide (reg [WP-1:0] n, reg [KB+SK-1:0] d);
    begin
        reg q, r;
        q = 0;
        r = n;
        for (int i=0; i < KB; i++) begin
            r <<= 1;
            q <<= 1;
            if (r >= d) begin
                r -= d;
                q |= 1;
            end
        end
        return q;
    end
endfunction

// Redondeo de v·2^s: suma medio LSB y desplaza (aritmético)
function reg [KB+SK-1:0] red (reg [WP-1:0] v, reg KB);
    begin
        if (KB > 0) begin
            return (v + (1 << (KB-1))) >> KB;
        end else begin
            return v;
        end
    end
endfunction

// Entradas
input reg [15:0] w; // giróscopo, LSB
input reg [31:0] z; // ángulo del acelerómetro, pasos
