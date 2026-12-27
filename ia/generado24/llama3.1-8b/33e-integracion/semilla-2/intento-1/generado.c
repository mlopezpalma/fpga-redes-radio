#include "convolucion.h"

int convolucion_carga(uintptr_t base, const int8_t k[9], unsigned desp, unsigned sesgo) {
    if (convolucion_comprueba(base) != 0) {
        // Comprobamos que el registro ID es correcto
        uint32_t id = CONVOLUCION_REG(base, CONVOLUCION_ID_OFS);
        if (id == CONVOLUCION_ID_RESET) {
            // Si es correcto, escribimos los pesos y otros parámetros
            convolucion_pon_fila0_k0(base, k[0]);
            convolucion_pon_fila0_k1(base, k[1]);
            convolucion_pon_fila0_k2(base, k[2]);
            convolucion_pon_fila1_k3(base, k[3]);
            convolucion_pon_fila1_k4(base, k[4]);
            convolucion_pon_fila1_k5(base, k[5]);
            convolucion_pon_fila2_k6(base, k[6]);
            convolucion_pon_fila2_k7(base, k[7]);
            convolucion_pon_fila2_k8(base, k[8]);

            convolucion_pon_escala_desp(base, desp);
            convolucion_pon_escala_sesgo(base, sesgo);

            return 0; // Operación realizada con éxito
        }
    }

    return -1; // Error al cargar los datos
}

// Tablas constantes para diferentes filtros
const int8_t media_k[9] = {57, 57, 57, 57, 57, 57, 57, 57, 57};
const int8_t gaussiano_k[9] = {1, 2, 1, 2, 4, 2, 1, 2, 1};
const int8_t realce_k[9] = {0, -1, 0, -1, 5, -1, 0, -1, 0};
const int8_t laplaciano_k[9] = {0, 1, 0, 1, -4, 1, 0, 1, 0};

void convolucion_media(uintptr_t base) {
    convolucion_carga(base, media_k, CONVOLUCION_ANCHO_RESET + 9, 0);
}

void convolucion_gaussiano(uintptr_t base) {
    convolucion_carga(base, gaussiano_k, CONVOLUCION_ANCHO_RESET + 4, 0);
}

void convolucion_realce(uintptr_t base) {
    convolucion_carga(base, realce_k, CONVOLUCION_ANCHO_RESET, 128);
}

void convolucion_laplaciano(uintptr_t base) {
    convolucion_carga(base, laplaciano_k, CONVOLUCION_ANCHO_RESET + 4, 128);
}
