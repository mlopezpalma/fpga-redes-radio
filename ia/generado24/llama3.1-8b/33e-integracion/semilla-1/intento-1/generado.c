#include "convolucion.h"

int convolucion_carga(uintptr_t base, const int8_t k[9], unsigned desp, unsigned sesgo) {
    if (convolucion_comprueba(base) == -1) return -1;
    
    // Escribir los pesos en la memoria del periférico
    convolucion_pon_fila0_k0(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K0, k[0]));
    convolucion_pon_fila0_k1(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K1, k[1]));
    convolucion_pon_fila0_k2(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K2, k[2]));
    
    convolucion_pon_fila1_k3(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K3, k[3]));
    convolucion_pon_fila1_k4(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K4, k[4]));
    convolucion_pon_fila1_k5(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K5, k[5]));
    
    convolucion_pon_fila2_k6(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K6, k[6]));
    convolucion_pon_fila2_k7(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K7, k[7]));
    convolucion_pon_fila2_k8(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K8, k[8]));
    
    // Escribir el desplazamiento y el sesgo en la memoria del periférico
    convolucion_pon_escala_desp(base, desp);
    convolucion_pon_escala_sesgo(base, sesgo);
    
    return 0;
}

int main() {
    int8_t media_k[] = {57, 57, 57, 57, 57, 57, 57, 57, 57};
    unsigned media_desp = 9;
    unsigned media_sesgo = 0;
    
    convolucion_carga(0x10000000, media_k, media_desp, media_sesgo);
    
    int8_t gaussiano_k[] = {1, 2, 1, 2, 4, 2, 1, 2, 1};
    unsigned gaussiano_desp = 4;
    unsigned gaussiano_sesgo = 0;
    
    convolucion_carga(0x10000000, gaussiano_k, gaussiano_desp, gaussiano_sesgo);
    
    int8_t realce_k[] = {0, -1, 0, -1, 5, -1, 0, -1, 0};
    unsigned realce_desp = 0;
    unsigned realce_sesgo = 0;
    
    convolucion_carga(0x10000000, realce_k, realce_desp, realce_sesgo);
    
    int8_t laplaciano_k[] = {0, 1, 0, 1, -4, 1, 0, 1, 0};
    unsigned laplaciano_desp = 0;
    unsigned laplaciano_sesgo = 128;
    
    convolucion_carga(0x10000000, laplaciano_k, laplaciano_desp, laplaciano_sesgo);
    
    return 0;
}
