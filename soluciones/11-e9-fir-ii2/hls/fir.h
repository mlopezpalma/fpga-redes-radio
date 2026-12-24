// FIR de 16 tomas para Vitis HLS: tipos y prototipos
#ifndef FIR_H
#define FIR_H
#include <ap_int.h>
#include <hls_stream.h>

#define N 16                  // tomas
#ifndef FIR_II
#define FIR_II 1              // intervalo de iniciación pedido
#endif
typedef ap_int<16> dato_t;    // muestra de entrada y de salida
typedef ap_int<16> coef_t;    // coeficiente en Q1.15
typedef ap_int<36> acc_t;     // 16 + 16 + log2(16) bits: no desborda

void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y);
#endif
