#include "hdl/40a-complementario/ip/sw/complementario.h"

#define ACCUMULADOR 0ull

int complementario_calibra(uintptr_t base, const int16_t *w, int n) {
    if (n < 1 || complementario_comprueba(base) == -1)
        return INT32_MIN;

    uint64_t suma = 0;
    for (int i = 0; i < n; i++) {
        suma += w[i];
    }

    int media = (suma >> 32) + ((suma & ((1ull << 32) - 1)) >> 31);

    // Redondea al entero más próximo
    if ((media * ACCUMULADOR) > ACCUMULADOR / 2)
        media++;
    else if ((media * ACCUMULADOR) < (ACCUMULADOR / 2) - 1)
        media--;

    uint16_t valor = (uint16_t)(media);

    complementario_pon_b0_valor(base, valor);

    return media;
}
