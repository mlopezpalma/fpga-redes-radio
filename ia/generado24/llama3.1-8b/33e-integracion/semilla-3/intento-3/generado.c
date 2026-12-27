#include "convolucion.h"

int convolucion_carga(uintptr_t base, const int8_t k[9], unsigned desp, unsigned sesgo) {
    // Comprueba si hay un convolucion en base
    if (convolucion_comprueba(base) != 0)
        return -1;

    // Escribe los pesos y el desplazamiento y el sesgo
    convolucion_pon_fila0_k0(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K0, k[0]));
    convolucion_pon_fila0_k1(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K1, k[1]));
    convolucion_pon_fila0_k2(base, CONVOLUCION_PON(CONVOLUCION_FILA0_K2, k[2]));
    convolucion_pon_fila1_k3(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K3, k[3]));
    convolucion_pon_fila1_k4(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K4, k[4]));
    convolucion_pon_fila1_k5(base, CONVOLUCION_PON(CONVOLUCION_FILA1_K5, k[5]));
    convolucion_pon_fila2_k6(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K6, k[6]));
    convolucion_pon_fila2_k7(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K7, k[7]));
    convolucion_pon_fila2_k8(base, CONVOLUCION_PON(CONVOLUCION_FILA2_K8, k[8]));

    convolucion_pon_escala_desp(base, desp);
    convolucion_pon_escala_sesgo(base, sesgo);

    return 0;
}

// Tablas constantes de filtros
const int8_t media[] = {57, 57, 57, 57, 57, 57, 57, 57, 57};
const int8_t gaussiano[] = {-1, -2, -1, 0, 4, 0, 1, 2, 1};
const int8_t realce[] = {0, -1, 0, -1, 5, -1, 0, -1, 0};
const int8_t laplaciano[] = {-1, 0, -1, 4, -16, 4, -1, 0, -1};

void convolucion_media(uintptr_t base) {
    const int8_t k[9] = {57, 57, 57, 57, 57, 57, 57, 57, 57};
    unsigned desp = 9;
    unsigned sesgo = 0;
    convolucion_carga(base, k, desp, sesgo);
}

void convolucion_gaussiano(uintptr_t base) {
    const int8_t k[9] = {-1, -2, -1, 0, 4, 0, 1, 2, 1};
    unsigned desp = 4;
    unsigned sesgo = 0;
    convolucion_carga(base, k, desp, sesgo);
}

void convolucion_realce(uintptr_t base) {
    const int8_t k[9] = {0, -1, 0, -1, 5, -1, 0, -1, 0};
    unsigned desp = 0;
    unsigned sesgo = 0;
    convolucion_carga(base, k, desp, sesgo);
}

void convolucion_laplaciano(uintptr_t base) {
    const int8_t k[9] = {-1, 0, -1, 4, -16, 4, -1, 0, -1};
    unsigned desp = 0;
    unsigned sesgo = 128;
    convolucion_carga(base, k, desp, sesgo);
}
