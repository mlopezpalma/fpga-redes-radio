#include <ap_fixed.h>
#include "fir.h"

void fir(hls::stream<ap_axiu<16, 0, 0, 0>> &x, hls::stream<ap_axiu<16, 0, 0, 0>> &y) {
    static ap_uint<32> delay[N] = {0}; // Linea de retardo con 32 bits
    static ap_fixed<36, FRAC+15> acc = 0; // Acumulador de 36 bits

    for (int i = 0; i < N; ++i) {
        if (!x.empty()) {
            x.read();
            delay[i % N] = x.data(); // Almacena la entrada en la línea de retardo
        }
        ap_fixed<32, FRAC> temp_acc = 0;
        for (int j = 0; j < N; ++j) {
            temp_acc += static_cast<ap_fixed<32, FRAC>>(delay[j]) * COEF[j];
        }
        acc = acc + temp_acc + ap_fixed<36, FRAC+15>((1 << (FRAC - 1)));
        y.write(static_cast<ap_axiu<16, 0, 0, 0>>((int)acc.to_int()));
    }
}
