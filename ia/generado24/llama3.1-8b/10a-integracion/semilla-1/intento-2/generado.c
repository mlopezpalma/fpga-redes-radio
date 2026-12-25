#include "ordena.h"
#include <stdio.h>
#include <stdint.h>
#include <string.h>

int ordena_comprueba(uintptr_t base) {
    uint32_t id = ORDENA_REG(base, ORDENA_ID_OFS);
    return (id == ORDENA_ID_RESET) ? 0 : -1;
}

uint32_t ordena_forma_n(uintptr_t base) {
    uint32_t forma = ORDENA_REG(base, ORDENA_FORMA_OFS);
    return (forma & ORDENA_FORMA_N_MSK) >> ORDENA_FORMA_N_POS;
}

uint32_t ordena_forma_w(uintptr_t base) {
    uint32_t forma = ORDENA_REG(base, ORDENA_FORMA_OFS);
    return (forma & ORDENA_FORMA_W_MSK) >> ORDENA_FORMA_W_POS;
}

int main() {
    uintptr_t base = 0x10000000; // /dev/mem en hexadecimal
    int comprueba = ordena_comprueba(base);
    if(comprueba == -1){
        printf("No hay un ordena de esta versión.\n");
        return 1;
    }
    
    uint32_t forma_n = ordena_forma_n(base);
    uint32_t forma_w = ordena_forma_w(base);

    printf("FORMA.N: %d\n", forma_n);
    printf("FORMA.W: %d\n", forma_w);

    // Preparación de los vectores para el DMA
    uint64_t b[64];
    memset(b, 0, sizeof(uint64_t) * 64); // Inicializar con ceros

    for (uint32_t i = 0; i < forma_n; i++) {
        b[i] |= ORDENA_PON(ORDENA_FORMA_N_POS, i);
    }

    for (uint32_t i = 0; i < forma_w; i++) {
        b[forma_n + i] |= ORDENA_PON(ORDENA_FORMA_W_POS, i);
    }

    // No se maneja el DMA en este ejemplo
    printf("Los vectores para el DMA están preparados.\n");
    return 0;
}
