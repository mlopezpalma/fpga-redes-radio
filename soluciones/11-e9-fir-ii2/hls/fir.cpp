// Ejercicio 11.9: el FIR de 11a con II = 2 y como mucho 8 multiplicadores
#include "fir.h"
#include "fir_coef.h"

static dato_t redondea(acc_t acc) {
    acc_t r = (acc + (1 << 14)) >> 15;          // redondeo al más cercano
    if (r > 32767) return 32767;                // saturación a 16 bits
    if (r < -32768) return -32768;
    return r;
}

void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
#pragma HLS INTERFACE mode=axis port=x
#pragma HLS INTERFACE mode=axis port=y
#pragma HLS INTERFACE mode=ap_ctrl_none port=return
#pragma HLS PIPELINE II=2 style=flp
#pragma HLS ALLOCATION operation instances=mul limit=8   // N / II
    static dato_t linea[N];
#pragma HLS ARRAY_PARTITION variable=linea type=complete
    dato_t m = x.read();
    acc_t acc = 0;
desplaza:
    for (int k = N - 1; k > 0; k--)
        linea[k] = linea[k - 1];
    linea[0] = m;
suma:
    for (int k = 0; k < N; k++)
        acc += linea[k] * COEF[k];
    y.write(redondea(acc));
}
