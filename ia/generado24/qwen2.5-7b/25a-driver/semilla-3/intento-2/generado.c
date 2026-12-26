#include "sigma_delta.h"

int sd_inicia(uintptr_t base) {
    if (sigma_delta_comprueba(base) != SIGMA_DELTA_ID_RESET)
        return -1;

    sigma_delta_pon_ctrl_en(base, 1);
    return 0;
}

void sd_pon(uintptr_t base, int16_t x) {
    uint32_t val = (uint32_t)x & SIGMA_DELTA_MUESTRA_VALOR_MSK;
    sigma_delta_pon_muestra_valor(base, val);
}

void sd_tono(uintptr_t base, const int16_t *tabla, int n, void (*espera)(void)) {
    for (int i = 0; i < n; ++i) {
        sd_pon(base, tabla[i]);
        espera();
    }
}
