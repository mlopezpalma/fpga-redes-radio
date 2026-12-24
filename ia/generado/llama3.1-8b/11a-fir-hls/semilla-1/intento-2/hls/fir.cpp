#include "hls.h"
#include "fir_coef.h"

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
        ap_int<16> yin = (acum + (1 << (15))) >> 15;

        // enviar la salida
        y.write(yin);
    }
}
