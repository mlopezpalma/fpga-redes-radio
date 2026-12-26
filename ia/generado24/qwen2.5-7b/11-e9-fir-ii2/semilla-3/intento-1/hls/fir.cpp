#include <ap_int.h>
#include <hls_stream.h>

#define N 16
#define B 16
#define FRAC 15

static const ap_fixed<FRAC+36, 36> COEF[N] = {
    -42, -177, -406, -352, 669, 2961, 5846, 7885,
    7885, 5846, 2961, 669, -352, -406, -177, -42
};

void fir(hls::stream<ap_uint<B>> &x, hls::stream<ap_uint<B>> &y) {
    static ap_fixed<FRAC+36, 36> linea[N];
    static ap_fixed<FRAC+36, 36> acc;
    
    #pragma HLS DATAFLOW
    #pragma HLS INTERFACE axis port=x
    #pragma HLS INTERFACE axis port=y
    #pragma HLS INTERFACE ap_ctrl_none port=return

    for (int i = 0; i < N; ++i) {
        linea[i] = 0;
    }

    for (int ii = 0; ii < 2; ++ii) { // Pipeline II=2 style=flp
        int k = 0;
        while (k < N) {
            ap_uint<B> x_in = x.read();
            for (int i = 0; i < N; ++i) {
                if (i > k) {
                    linea[i] = linea[i-1];
                } else {
                    linea[i] = x_in;
                }
            }
            for (int i = 0; i < N; ++i) {
                acc += COEF[i] * linea[i];
            }
            y.write(ap_uint<B>(acc + (1 << (FRAC - 1))) >> FRAC);
        k++;
        }
    }
}
