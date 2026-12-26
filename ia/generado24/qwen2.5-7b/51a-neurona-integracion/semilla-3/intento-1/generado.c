#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include "neurona.h"

int neurona_programa(uintptr_t base, double M) {
    uint32_t m0 = 0;
    int desp = 63;

    if (M >= pow(2, 15)) return -1; // M ≥ 2^15

    frexp(M, &desp);
    while (desp > 63) {
        M *= 2;
        desp--;
    }
    while (desp < 1) {
        M /= 2;
        desp++;
    }

    if (desp < 1 || desp > 63) return -1; // desp cae fuera de 1 a 63

    m0 = (uint32_t)(M * pow(2, 15));

    if (m0 >= 0x8000 && m0 <= 0xFFFF) {
        neurona_pon_m0_valor(base, m0);
        neurona_pon_desp_valor(base, desp);
        return 0;
    } else {
        return -1; // m0 fuera de rango
    }
}

int main() {
    uintptr_t base = (uintptr_t)/dev/uio0; // Simulación del mapa
    double M = 3.456;

    if (neurona_comprueba(base) != 0) {
        printf("No es una neurona válida.\n");
        return -1;
    }

    int result = neurona_programa(base, M);
    if (result == 0) {
        printf("Neurona programada correctamente con m0: %u y desp: %d\n", 
               NEURONA_REG(base, NEURONA_M0_OFS), NEURONA_REG(base, NEURONA_DESP_OFS));
    } else {
        printf("No se pudo programar la neurona.\n");
    }

    return 0;
}
