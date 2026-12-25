#include <systemc>
#include "fir.h"

void fir(hls::stream<ap_axiu<16, 0, 0, 0>> &x, hls::stream<ap_axiu<16, 0, 0, 0>> &y) {
    static int delay[N] = {0};
    static ap_uint<36> acc = 0;

    for (int i = 0; i < N; ++i) {
        if (!x.empty()) {
            x.read();
            delay[i % N] = x.data();
        }
        ap_uint<16> temp_acc = 0;
        for (int j = 0; j < N; ++j) {
            temp_acc += static_cast<ap_uint<16>>(delay[j]) * COEF[j];
        }
        acc = (acc + temp_acc + (1 << (FRAC - 1))) >> FRAC;
        y.write(static_cast<ap_axiu<16, 0, 0, 0>>((int)acc));
    }
}
