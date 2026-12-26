#include "hdl/40a-complementario/ip/sw/complementario.h"

int complementario_calibra(uintptr_t base, const int16_t *w, int n) {
    uint64_t acumulador = 0;
    int i;

    if (complementario_comprueba(base) == -1 || n < 1) {
        return INT32_MIN;
    }

    for (i = 0; i < n; i++) {
        acumulador += (uint64_t)w[i];
    }

    uint16_t media = (uint16_t)((acumulador + (1ULL << 31)) >> 32);

    complementario_pon_b0_valor(base, COMPLEMENTARIO_PON(COMPLEMENTARIO_B0_VALOR_POS, COMPLEMENTARIO_B0_VALOR_MSK));

    return media;
}
