// FIR de 16 tomas con coeficientes Q1.15 y acumulador de 36 bits, redondeo al más cercano (+2^14, >>15) y saturación a 16 bits.
void fir(hls::stream<ap_int<16>> &x, hls::stream<ap_int<16>> &y) {
    static const coef_t COEF[N] = {
        -42, -177, -406, -352, 669, 2961, 5846, 7885,
        7885, 5846, 2961, 669, -352, -406, -177, -42
    };

    ap_int<36> acum = 0;
    hls::stream<ap_int<16>> lineas(N);
    for (int i = 0; i < N; ++i) {
        lineas[i] = x.read();
    }

    while (true) {
        // leer y procesar una muestra
        ap_int<16> xin = x.read();
        if (!xin) break;

        // calcular la suma de productos
        acum = 0;
        for (int i = 0; i < N; ++i) {
            acum += COEF[i] * lineas[i];
        }

        // redondear y saturar
        ap_int<16> yin = acum + (1 << (FRAC - 1)) >> FRAC;
        yin = hls::saturation::Saturate(yin, AP_INT_MIN, AP_INT_MAX);

        // enviar la salida
        y.write(yin);
    }
}
