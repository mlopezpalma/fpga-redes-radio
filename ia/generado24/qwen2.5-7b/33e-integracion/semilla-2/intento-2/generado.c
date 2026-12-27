#include "convolucion.h"

#define MEDIA_K {57, 57, 57}
#define GAUSSIANO_K {{1, 2, 1}, {2, 4, 2}, {1, 2, 1}}
#define REALCE_K {{0, -1, 0}, {-1, 5, -1}, {0, -1, 0}}
#define LAPLACIANO_K {{0, 1, 0}, {1, -4, 1}, {0, 1, 0}}
#define LAPLACIANO_B 128

int convolucion_carga(uintptr_t base, const int8_t k[9], unsigned desp, unsigned sesgo) {
    if (convolucion_comprueba(base) != CONVOLUCION_ID_RESET)
        return -1;

    for (unsigned i = 0; i < 3; ++i) {
        convolucion_pon_fila0_k0(base, k[i]);
        convolucion_pon_fila0_k1(base, k[i + 3] << 8);
        convolucion_pon_fila0_k2(base, k[i + 6] << 16);

        convolucion_pon_fila1_k3(base, k[i + 9]);
        convolucion_pon_fila1_k4(base, k[i + 12] << 8);
        convolucion_pon_fila1_k5(base, k[i + 15] << 16);

        convolucion_pon_fila2_k6(base, k[i + 18]);
        convolucion_pon_fila2_k7(base, k[i + 21] << 8);
        convolucion_pon_fila2_k8(base, k[i + 24] << 16);
    }

    convolucion_pon_escala_desp(base, desp);
    convolucion_pon_escala_sesgo(base, sesgo);

    return 0;
}

const int8_t media_k[9] = MEDIA_K;
const unsigned media_d = CONVOLUCION_ESCALA_DESP_POS + 1 << CONVOLUCION_ESCALA_DESP_MSK;
const uint32_t media_s = CONVOLUCION_ESCALA_SESGO_POS + 8 << CONVOLUCION_ESCALA_SESGO_MSK;

const int8_t gaussiano_k[9] = GAUSSIANO_K[0][0], gaussiano_d = 4, gaussiano_s = 0;
const uint32_t gaussiano_ds = CONVOLUCION_ESCALA_DESP_POS + gaussiano_d << CONVOLUCION_ESCALA_DESP_MSK;
const uint32_t gaussiano_sesgo = CONVOLUCION_ESCALA_SESGO_POS + gaussiano_s << CONVOLUCION_ESCALA_SESGO_MSK;

const int8_t realce_k[9] = REALCE_K[0][0], realce_d = 4, realce_s = -128;
const uint32_t realce_ds = CONVOLUCION_ESCALA_DESP_POS + realce_d << CONVOLUCION_ESCALA_DESP_MSK;
const uint32_t realce_sesgo = CONVOLUCION_ESCALA_SESGO_POS + realce_s << CONVOLUCION_ESCALA_SESGO_MSK;

const int8_t laplaciano_k[9] = LAPLACIANO_K[0][0], laplaciano_d = 2, laplaciano_b = LAPLACIANO_B;
const uint32_t laplaciano_ds = CONVOLUCION_ESCALA_DESP_POS + laplaciano_d << CONVOLUCION_ESCALA_DESP_MSK;
const uint32_t laplaciano_sesgo = CONVOLUCION_ESCALA_SESGO_POS + laplaciano_b << CONVOLUCION_ESCALA_SESGO_MSK;
