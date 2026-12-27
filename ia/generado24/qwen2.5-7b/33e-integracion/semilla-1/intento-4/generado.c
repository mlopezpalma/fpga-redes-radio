#include <stdint.h>

#ifndef CONVOLUCION_C
#define CONVOLUCION_C

int convolucion_carga(uintptr_t base, const int8_t k[9], unsigned desp, unsigned sesgo) {
    if (CONVOLUCION_REG(base, CONVOLUCION_ID_OFS) != CONVOLUCION_ID_RESET) return -1; // Comprueba el ID
    convolucion_pon_fila0_k0(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K0_POS, (uint32_t)(k[0])));
    convolucion_pon_fila0_k1(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K1_POS, (uint32_t)(k[1])));
    convolucion_pon_fila0_k2(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K2_POS, (uint32_t)(k[2])));
    convolucion_pon_fila1_k3(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K3_POS, (uint32_t)(k[3])));
    convolucion_pon_fila1_k4(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K4_POS, (uint32_t)(k[4])));
    convolucion_pon_fila1_k5(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K5_POS, (uint32_t)(k[5])));
    convolucion_pon_fila2_k6(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K6_POS, (uint32_t)(k[6])));
    convolucion_pon_fila2_k7(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K7_POS, (uint32_t)(k[7])));
    convolucion_pon_fila2_k8(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K8_POS, (uint32_t)(k[8])));
    convolucion_pon_escala_desp(base, CONVOLUCION_PON(CONVOLUCION_ESCALA_DESP_POS, desp));
    convolucion_pon_escala_sesgo(base, CONVOLUCION_PON(CONVOLUCION_ESCALA_SESGO_POS, sesgo));
    return 0;
}

#endif
