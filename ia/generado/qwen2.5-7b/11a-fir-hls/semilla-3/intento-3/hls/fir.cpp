#include <ap_int.h>
#include <hls_stream.h>

#define N 16

typedef ap_fixed<16, 15> dato_t;
typedef ap_fixed<32, 17> acu_t;

static const int COEF[N] = {
    -42, -177, -406, -352, 669, 2961, 5846, 7885,
    7885, 5846, 2961, 669, -352, -406, -177, -42
};

void fir(hls::stream<dato_t> &x, hls::stream<acu_t> &y) {
    static acu_t linea[N];
    static acu_t acc;
    static int i = 0;

    if (i == N) {
        i = 0;
    }

    dato_t x_i = x.read();
    linea[i] = x_i;

    for (int k = 0; k < N; k++) {
        acc += COEF[k] * linea[(i + N - k) % N];
    }

    y.write(acc / (1 << 15) >> 16);

    i++;
}

void fir_kernel(hls::stream<dato_t> &x, hls::stream<acu_t> &y) {
#pragma HLS INTERFACE axis port=x
#pragma HLS INTERFACE axis port=y
#pragma HLS INTERFACE ap_ctrl_none port=return
#pragma HLS PIPELINE II=1 style=flp

    static acu_t linea[N];
    static acu_t acc;
    static int i = 0;

    if (i == N) {
        i = 0;
    }

    dato_t x_i = x.read();
    linea[i] = x_i;

    for (int k = 0; k < N; k++) {
        acc += COEF[k] * linea[(i + N - k) % N];
    }

    y.write(acc / (1 << 15) >> 16);

    i++;
}
