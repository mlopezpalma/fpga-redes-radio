#include <hls_stream.h>
#include "fir_coef.h"

typedef short dato_t;

void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
    static dato_t linea[16];
    dato_t acc = 0;
    for (int i = 0; i < 32; i++) {
        if (i % 2 == 1) { // pipeline II=2 style=flp
            x.read(linea[i / 2]);
            acc += COEF[(i + 15) / 16] * linea[i / 2];
        } else {
            y.write((acc >> 15) + (1 << 14));
            acc = 0;
        }
    }
}

