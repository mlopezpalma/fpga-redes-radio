#include <stdint.h>
#include <math.h>

int complementario_calibra(uintptr_t base, const int16_t *w, int n) {
    if (n < 1 || COMPLEMENTARIO_REG(base, COMPLEMENTARIO_ID_OFS) != COMPLEMENTARIO_ID_RESET) {
        return INT32_MIN;
    }

    uint64_t suma = 0;
    for (int i = 0; i < n; ++i) {
        suma += w[i];
    }
    int16_t media = round(suma / n);

    if (media > 0x7FFF) {
        media = 0x7FFF;
    } else if (media < -0x8000) {
        media = -0x8000;
    }

    complementario_pon_b0_valor(base, COMPLEMENTARIO_B0_VALOR_POS, media);
    return media;
}
