#include <systemc>
#include "ap_int.h"
#include "fir_coef.h"

#define N 16

using namespace sc_core;
using namespace std;

typedef ap_int<16> dato_t;
typedef ap_fixed<32, 15> acc_t;

static const coef_t COEF[N] = {
    -42, -177, -406, -352, 669, 2961, 5846, 7885,
    7885, 5846, 2961, 669, -352, -406, -177, -42
};

void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
    static acc_t linea[N];
    static int i = 0;

    if (i == N) i = 0;

    dato_t x_dato = x.read();
    linea[i++] = x_dato;
    if (i < N) return;

    acc_t acc(0);
    for (int k = 0; k < N; k++) {
        acc += COEF[k] * linea[(N - 1 - k)];
    }

    dato_t y_dato = (acc + (1 << 14)) >> 15;
    if (y_dato > 32767) y_dato = 32767;
    else if (y_dato < -32768) y_dato = -32768;

    y.write(y_dato);
}
