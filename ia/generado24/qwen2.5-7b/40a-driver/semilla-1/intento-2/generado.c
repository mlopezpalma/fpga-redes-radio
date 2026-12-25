#include <stdint.h>
#include "complementario.h"

int complementario_calibra(uintptr_t base, const int16_t *w, int n) {
    uint64_t acumulador = 0;
    if (n < 1 || complementario_comprueba(base) != COMPLEMENTARIO_ID_RESET) {
        return INT32_MIN;
    }
    for (int i = 0; i < n; ++i) {
        acumulador += w[i];
    }
    int64_t media64 = (acumulador + ((uint64_t)n / 2)) >> 1;
    if (media64 < INT16_MIN || media64 > INT16_MAX) {
        return INT32_MIN;
    }
    int16_t media = (int16_t)media64;
    complementario_pon_b0_valor(base, media);
    return media;
}
