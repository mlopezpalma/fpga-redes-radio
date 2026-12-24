// Variantes para medir el II y la latencia (solo csynth; no van al banco)
#include "fir.h"
#include "fir_coef.h"

// 1) El mismo FIR sin segmentar: cada bucle, una iteración tras otra
void fir_secuencial(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
#pragma HLS INTERFACE mode=axis port=x
#pragma HLS INTERFACE mode=axis port=y
#pragma HLS INTERFACE mode=ap_ctrl_none port=return
    static dato_t linea[N];
    dato_t m = x.read();
    acc_t acc = 0;
desplaza:
    for (int k = N - 1; k > 0; k--) {
#pragma HLS PIPELINE off
        linea[k] = linea[k - 1];
    }
    linea[0] = m;
suma:
    for (int k = 0; k < N; k++) {
#pragma HLS PIPELINE off
        acc += linea[k] * COEF[k];
    }
    acc_t r = (acc + (1 << 14)) >> 15;
    y.write(r > 32767 ? acc_t(32767) : (r < -32768 ? acc_t(-32768) : r));
}

// 2) El FIR con II > 1 y como mucho N/II multiplicadores: obliga a compartirlos
void fir_compartido(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
#pragma HLS INTERFACE mode=axis port=x
#pragma HLS INTERFACE mode=axis port=y
#pragma HLS INTERFACE mode=ap_ctrl_none port=return
#pragma HLS PIPELINE II=FIR_II style=flp
#pragma HLS ALLOCATION operation instances=mul limit=N/FIR_II
    static dato_t linea[N];
#pragma HLS ARRAY_PARTITION variable=linea type=complete
    dato_t m = x.read();
    acc_t acc = 0;
    for (int k = N - 1; k > 0; k--)
        linea[k] = linea[k - 1];
    linea[0] = m;
    for (int k = 0; k < N; k++)
        acc += linea[k] * COEF[k];
    acc_t r = (acc + (1 << 14)) >> 15;
    y.write(r > 32767 ? acc_t(32767) : (r < -32768 ? acc_t(-32768) : r));
}

// 3) Producto escalar en coma flotante: la suma realimentada limita el II
#define M 64
float prod_float(const float a[M], const float b[M]) {
    float s = 0;
bucle:
    for (int i = 0; i < M; i++) {
#pragma HLS PIPELINE II=1
        s += a[i] * b[i];
    }
    return s;
}

// 3b) K sumas parciales: la dependencia salta K iteraciones (distancia K)
#ifndef K
#define K 8
#endif
float prod_float_k(const float a[M], const float b[M]) {
    float p[K];
#pragma HLS ARRAY_PARTITION variable=p type=complete
    for (int k = 0; k < K; k++)
        p[k] = 0;
bucle:
    for (int i = 0; i < M; i++) {
#pragma HLS PIPELINE II=1
#pragma HLS DEPENDENCE variable=p type=inter direction=RAW distance=K true
        p[i % K] += a[i] * b[i];
    }
    float s = 0;
    for (int k = 0; k < K; k++)
        s += p[k];
    return s;
}

// 4) Producto escalar entero desenrollado U veces: los puertos de memoria limitan el II
#ifndef U
#define U 1
#endif
ap_int<40> prod_int(const ap_int<16> a[M], const ap_int<16> b[M]) {
#pragma HLS INTERFACE mode=ap_memory port=a storage_type=ram_2p
#pragma HLS INTERFACE mode=ap_memory port=b storage_type=ram_2p
#ifdef PARTE
#pragma HLS ARRAY_PARTITION variable=a type=cyclic factor=U
#pragma HLS ARRAY_PARTITION variable=b type=cyclic factor=U
#endif
    ap_int<40> s = 0;
bucle:
    for (int i = 0; i < M; i++) {
#pragma HLS PIPELINE II=1
#pragma HLS UNROLL factor=U
        s += a[i] * b[i];
    }
    return s;
}
