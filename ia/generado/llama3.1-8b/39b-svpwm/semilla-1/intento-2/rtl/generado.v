// Módulo para la SVPWM con Clarke inversa y secuencia cero.
module svpwm(
    input  clk,
    input  rst,

    // Entradas: (valfa, vbeta) con signo de W bits.
    input  [W-1:0] val_ent,
    output reg [W-1:0] val_sal,

    // Salidas: tres comparaciones de 0 a 2^B y el PWM centrado.
    output reg [B-1:0] ca,
    output reg [B-1:0] cb,
    output reg [B-1:0] cc,
    output reg pwm_a,
    output reg pwm_b,
    output reg pwm_c,
    output reg pico
);

    // Definición de constantes.
    localparam W = 16;
    localparam B = 11;
    localparam C3 = 56756;

    // Inicialización de variables.
    reg [W-1:0] valfa, vbeta;
    reg [B-1:0] c;
    reg [B-1:0] ca_reg, cb_reg, cc_reg;
    reg pwm_a_reg, pwm_b_reg, pwm_c_reg;
    reg pico_reg;

    // Comportamiento en reset.
    always @(posedge rst) begin
        valfa <= 0;
        vbeta <= 0;
        c <= 0;
        ca_reg <= 0;
        cb_reg <= 0;
        cc_reg <= 0;
        pwm_a_reg <= 0;
        pwm_b_reg <= 0;
        pwm_c_reg <= 0;
        pico_reg <= 0;
    end

    // Comportamiento en cada ciclo del reloj.
    always @(posedge clk) begin
        if (rst == 1) begin
            valfa <= 0;
            vbeta <= 0;
            c <= 0;
            ca_reg <= 0;
            cb_reg <= 0;
            cc_reg <= 0;
            pwm_a_reg <= 0;
            pwm_b_reg <= 0;
            pwm_c_reg <= 0;
            pico_reg <= 0;
        end
        else begin
            // Clarke inversa con √3/2 en Q0.16 (redondeo sumando 2^15 y desplazando 16).
            valfa <= val_ent;
            vbeta <= ((C3 * vbeta + (1 << 15)) >> 16);

            // Secuencia cero v0 = −(máx+mín)/2 con desplazamiento aritmético.
            reg [W-1:0] vx, vy, vz, v0;
            vx <= valfa >> 1;
            vy <= C3 * vbeta + (1 << 15);
            vz <= -vx;
            v0 <= -(max(vx, vy, vz) + min(vx, vy, vz)) >> 1;

            // c = 2^(B-1) + redondeo((v+v0)/2^(W-1-B)) saturado a [0, 2^B].
            reg [W-1:0] v;
            v <= (vx, vy - vx, vz - vx);
            c <= ((sum(v) + sum(v0) + (1 << (W-1-B))) >> (W-1-B)) + (1 << B-1);

            // Comparaciones cargadas al empezar el periodo.
            ca_reg <= min(max(c[0], 0), 1 << B);
            cb_reg <= min(max(c[1], 0), 1 << B);
            cc_reg <= min(max(c[2], 0), 1 << B);

            // PWM = portadora < c, registrado.
            pwm_a_reg <= (ca_reg < c[0]) ? 1 : 0;
            pwm_b_reg <= (cb_reg < c[1]) ? 1 : 0;
            pwm_c_reg <= (cc_reg < c[2]) ? 1 : 0;

            // Pico = 1 en el ciclo central.
            pico_reg <= ((sum(c) > 3 * (1 << B-1)) && (pwm_a_reg == 1));

            // Latencia de 6 ciclos de val_ent a val_sal.
            if (val_ent != 0)
                begin
                    ca <= ca_reg;
                    cb <= cb_reg;
                    cc <= cc_reg;
                    pwm_a <= pwm_a_reg;
                    pwm_b <= pwm_b_reg;
                    pwm_c <= pwm_c_reg;
                    pico <= pico_reg;
                end

            // Actualización de las variables.
            val_sal <= valfa;

            // Reset síncrono.
            if (rst == 1)
                begin
                    ca <= 0;
                    cb <= 0;
                    cc <= 0;
                    pwm_a <= 0;
                    pwm_b <= 0;
                    pwm_c <= 0;
                    pico <= 0;
                end

        end

    endmodule
