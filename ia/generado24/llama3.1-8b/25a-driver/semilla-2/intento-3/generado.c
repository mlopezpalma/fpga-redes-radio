#include "sigma_delta.h"

int sd_inicia(uintptr_t base) {
    if (sigma_delta_comprueba(base) == -1) return -1;
    uint32_t ctrl = sigma_delta_ctrl_en(base);
    sigma_delta_pon_ctrl_en(base, ctrl | SIGMA_DELTA_PON(SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS), 1));
    return 0;
}

void sd_pon(uintptr_t base, int16_t x) {
    uint32_t muestra_valor = (uint32_t)x & 0xFFFF;
    sigma_delta_pon_muestra_valor(base, muestra_valor);
}

void sd_tono(uintptr_t base, const int16_t *tabla, int n, void (*espera)(void)) {
    for (int i = 0; i < n; i++) {
        sd_pon(base, tabla[i]);
        espera();
    }
}
