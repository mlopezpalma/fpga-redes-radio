#include "complementario.h"

int complementario_calibra(uintptr_t base, const int16_t *w, int n) {
    if (n < 1 || complementario_comprueba(base) == -1)
        return INT32_MIN;

    uint64_t suma = 0;
    for (int i = 0; i < n; i++) {
        suma += w[i];
    }

    int16_t media = (int16_t)((suma + (1ULL << 31)) >> 32);

    complementario_pon_b0_valor(base, COMPLEMENTARIO_PON(COMPLEMENTARIO_B0_VALOR, media));

    return media;
}
