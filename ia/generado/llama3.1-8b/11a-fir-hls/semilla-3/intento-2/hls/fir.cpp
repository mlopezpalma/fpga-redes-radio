#include <ap_int.h>
#include "fir_coef.h"

typedef ap_int<16> dato_t;

void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
    ap_int<36> acum = 0;
    static const ap_int<15> COEF[N] = {-42, -177, -406, -352, 669, 2961, 5846, 7885,
                                      7885, 5846, 2961, 669, -352, -406, -177, -42};

    for (int k = 0; k < N; ++k) {
        ap_int<36> producto = COEF[k] * x.read();
        acum += producto;
    }

    y.write(ap_int<16>((acum + (1 << (15))) >> 15));
}
