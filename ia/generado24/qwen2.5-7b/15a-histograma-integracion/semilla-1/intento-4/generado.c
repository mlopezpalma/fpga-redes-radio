#include <stdint.h>

#define CASILLAS 1024u

void hist_borra(uintptr_t base) {
    uint32_t i = 0;
    do {
        histograma_pon_ctrl_en(base, HISTOGRAMA_PON(HISTOGRAMA_CTRL_EN_POS, 1));
        while (HISTOGRAMA_CAMPO(histograma_estado_listo(base), HISTOGRAMA_ESTADO_LISTO_MSK) == 0)
            ;
        histograma_pon_ctrl_en(base, HISTOGRAMA_PON(HISTOGRAMA_CTRL_EN_POS, 0));
    } while (++i < 10); // Límite de iteraciones
}

int hist_lee(uintptr_t base, uint32_t *cuentas, int n) {
    if (HISTOGRAMA_CAMPO(histograma_id(base), HISTOGRAMA_ID_POS) != HISTOGRAMA_ID_RESET)
        return -1;
    if (n > CASILLAS)
        return -1;

    for (int i = 0; i < n; ++i) {
        histograma_pon_dir_valor(base, HISTOGRAMA_PON(HISTOGRAMA_DIR_VALOR_POS, i));
        cuentas[i] = HISTOGRAMA_CAMPO(histograma_cuenta_valor(base), HISTOGRAMA_CUENTA_VALOR_MSK);
    }

    return n;
}

uint32_t histograma_estado_listo(uintptr_t base) {
    return HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS);
}

uint32_t histograma_id(uintptr_t base) {
    return HISTOGRAMA_REG(base, HISTOGRAMA_ID_OFS);
}

void histograma_pon_ctrl_en(uintptr_t base, uint32_t v) {
    HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS) = HISTOGRAMA_PON(HISTOGRAMA_CTRL_EN_POS, v & 1u);
}

uint32_t histograma_casillas_valor(uintptr_t base) {
    return HISTOGRAMA_REG(base, HISTOGRAMA_CASILLAS_OFS);
}

uint32_t histograma_dir_valor(uintptr_t base) {
    return HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS);
}

void histograma_pon_dir_valor(uintptr_t base, uint32_t v) {
    HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS) = HISTOGRAMA_PON(HISTOGRAMA_DIR_VALOR_POS, v & 0x3Fu);
}

uint32_t histograma_cuenta_valor(uintptr_t base) {
    return HISTOGRAMA_REG(base, HISTOGRAMA_CUENTA_OFS);
}
