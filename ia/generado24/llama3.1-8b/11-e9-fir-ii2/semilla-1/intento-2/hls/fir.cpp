// Generado por Vitis HLS 2024.2: fir.cpp
#include "fir_coef.h"

typedef short dato_t;

#pragma hls_pipeline II = 2 style = flp allocation operation_instances = mul limit = 8
void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
    static dato_t linea[N];
    dato_t accu;
    for (int n = 0; n < N; n++) {
        if (n == 0) { // línea de retardo a cero
            x.read(linea[0]);
            accu = COEF[n] * linea[0];
        } else {
            x.read(linea[n]);
            accu += COEF[n] * linea[n];
        }
        y.write((accu + (1 << (FRAC - 1))) >> FRAC);
    }
}

