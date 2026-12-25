#include <stdint.h>
#include "sigma_delta.h"

int sigma_delta_comprueba(uintptr_t base) {
    return SIGMA_DELTA_ID_RESET == SIGMA_DELTA_REG(base, SIGMA_DELTA_ID_OFS);
}

uint32_t sigma_delta_ctrl_en(uintptr_t base) {
    return (SIGMA_DELTA_PON(SIGMA_DELTA_CTRL_EN_MSK, 1)) & SIGMA_DELTA_CAMPO(SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS), SIGMA_DELTA_CTRL_EN_POS);
}

void sigma_delta_pon_ctrl_en(uintptr_t base, uint32_t v) {
    uint32_t ctrl = SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS);
    if (v)
        ctrl |= SIGMA_DELTA_PON(SIGMA_DELTA_CTRL_EN_MSK, 1);
    else
        ctrl &= ~SIGMA_DELTA_PON(SIGMA_DELTA_CTRL_EN_MSK, v & 0x1u);
    SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS) = ctrl;
}

uint32_t sigma_delta_muestra_valor(uintptr_t base) {
    return (SIGMA_DELTA_PON(SIGMA_DELTA_MUESTRA_VALOR_MSK, 1)) & SIGMA_DELTA_CAMPO(SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS), SIGMA_DELTA_MUESTRA_VALOR_POS);
}

void sigma_delta_pon_muestra_valor(uintptr_t base, uint32_t v) {
    SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS) = SIGMA_DELTA_PON(SIGMA_DELTA_MUESTRA_VALOR_MSK, v & 0xFFFFu);
}

uint32_t sigma_delta_orden_valor(uintptr_t base) {
    return (SIGMA_DELTA_PON(SIGMA_DELTA_ORDEN_VALOR_MSK, 1)) & SIGMA_DELTA_CAMPO(SIGMA_DELTA_REG(base, SIGMA_DELTA_ORDEN_OFS), SIGMA_DELTA_ORDEN_VALOR_POS);
}

void sd_inicia(uintptr_t base) {
    if (sigma_delta_comprueba(base)) {
        sigma_delta_pon_ctrl_en(base, 1);
    }
}

void sd_pon(uintptr_t base, int16_t x) {
    uint32_t muestra = (uint32_t)x & SIGMA_DELTA_MUESTRA_VALOR_MSK;
    sigma_delta_pon_muestra_valor(base, muestra);
}

void sd_tono(uintptr_t base, const int16_t *tabla, int n, void (*espera)(void)) {
    for (int i = 0; i < n; ++i) {
        sd_pon(base, tabla[i]);
        espera();
    }
}
