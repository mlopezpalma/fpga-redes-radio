#include <hls_stream.h>
#include "fir_coef.h"

#define N 16
#define B 16
#define FRAC 15
#define II 2

typedef short dato_t;
typedef signed int coef_t;

void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
    static const coef_t COEF[N] = {
        -42, -177, -406, -352, 669, 2961, 5846, 7885,
        7885, 5846, 2961, 669, -352, -406, -177, -42,
    };

    dato_t linea[N];
    dato_t acc = 0;
    for (int i = 0; i < N * II; ++i) {
        x.read(linea[i % N]);
        acc += COEF[(i + 1) % N] * linea[(i - 1 + N) % N];
        y.write((acc >> FRAC) + (1 << (FRAC - 1)));
    }
}
