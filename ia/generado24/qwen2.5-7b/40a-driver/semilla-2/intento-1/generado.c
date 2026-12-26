#include <stdint.h>

int complementario_calibra(uintptr_t base, const int16_t *w, int n) {
    if (n < 1) return INT32_MIN;

    uint64_t acumulador = 0;
    for (int i = 0; i < n; ++i) {
        acumulador += w[i];
    }
    int32_t media = (int32_t)(acumulador + (1 << 31)) >> 31;

    if (complementario_comprueba(base) != COMPLEMENTARIO_ID_RESET) return INT32_MIN;

    uint32_t valor_b0 = complementario_b0_valor(base);
    if (valor_b0 == 0xFFFFFFFF) return INT32_MIN;

    media = (int16_t)(media + 0x8000) >> 16;
    complementario_pon_b0_valor(base, media);

    return media;
}
