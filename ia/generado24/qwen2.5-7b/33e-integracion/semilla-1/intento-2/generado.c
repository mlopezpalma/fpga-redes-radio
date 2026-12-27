#include <stdint.h>

#ifndef CONVOLUCION_C
#define CONVOLUCION_C

int convolucion_carga(uintptr_t base, const int8_t k[9], unsigned desp, unsigned sesgo) {
    if (convolucion_comprueba(base) != CONVOLUCION_ID_RESET) return -1; // Comprueba el ID
    convolucion_pon_fila0_k0(base, (uint32_t)(k[0]));
    convolucion_pon_fila0_k1(base, (uint32_t)(k[1]));
    convolucion_pon_fila0_k2(base, (uint32_t)(k[2]));
    convolucion_pon_fila1_k3(base, (uint32_t)(k[3]));
    convolucion_pon_fila1_k4(base, (uint32_t)(k[4]));
    convolucion_pon_fila1_k5(base, (uint32_t)(k[5]));
    convolucion_pon_fila2_k6(base, (uint32_t)(k[6]));
    convolucion_pon_fila2_k7(base, (uint32_t)(k[7]));
    convolucion_pon_fila2_k8(base, (uint32_t)(k[8]));
    convolucion_pon_escala_desp(base, desp);
    convolucion_pon_escala_sesgo(base, sesgo);
    return 0;
}

#endif
