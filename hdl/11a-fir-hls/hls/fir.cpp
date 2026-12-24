// FIR de 16 tomas en flujo: una muestra por ciclo (II = 1)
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
#pragma HLS PIPELINE II=FIR_II style=flp   // se vacía aunque no entren datos
    static dato_t linea[N];                     // línea de retardo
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
