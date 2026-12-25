#include <stdint.h>
#include "complementario.h"

int complementario_calibra(uintptr_t base, const int16_t *w, int n) {
    uint32_t acumulador = 0;
    if (n < 1 || complementario_comprueba(base) != COMPLEMENTARIO_ID_RESET) {
        return INT32_MIN;
    }
    for (int i = 0; i < n; ++i) {
        acumulador += w[i];
    }
    int64_t media64 = acumulador + (n / 2);
    int16_t media = (int16_t)(media64 >> 1); // Redondeo hacia el entero más próximo
    if (media < INT16_MIN || media > INT16_MAX) {
        return INT32_MIN;
    }
    complementario_pon_b0_valor(base, media);
    return media;
}
