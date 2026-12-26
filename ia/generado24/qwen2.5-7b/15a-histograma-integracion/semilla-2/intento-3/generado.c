#include <stdint.h>
#include <stdio.h>

#define HISTOGRAMA_ID 0x15A00100u
#define CASILLAS 1024

void hist_borra(uintptr_t base) {
    uint32_t i = 0;
    while ((HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS) & HISTOGRAMA_ESTADO_LISTO_MSK) == 0 && i < 10000) {
        i++;
    }
    if (i >= 10000) {
        printf("Timeout en hist_borra\n");
        return;
    }
    uint32_t control = HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS);
    HISTOGRAMA_PON(control, HISTOGRAMA_CTRL_EN_POS, 0);
    HISTOGRAMA_ Pon(control, HISTOGRAMA_CTRL_EN_POS, 1);
    while ((HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS) & HISTOGRAMA_ESTADO_LISTO_MSK) == 0 && i < 10000) {
        i++;
    }
    if (i >= 10000) {
        printf("Timeout en hist_borra\n");
    }
}

int hist_lee(uintptr_t base, uint32_t *cuentas, int n) {
    uint32_t id = HISTOGRAMA_REG(base, HISTOGRAMA_ID_OFS);
    if (id != HISTOGRAMA_ID_RESET || n > CASILLAS) {
        return -1;
    }
    for (int i = 0; i < n; i++) {
        uint32_t dir = HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS);
        if ((dir & HISTOGRAMA_DIR_VALOR_MSK) > CASILLAS) {
            return -1;
        }
        HISTOGRAMA_ Pon(HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS), HISTOGRAMA_DIR_VAL_POS, dir & HISTOGRAMA_DIR_VALOR_MSK);
        cuentas[i] = (HISTOGRAMA_REG(base, HISTOGRAMA_CUENTA_OFS) >> 2) & HISTOGRAMA_CASILLAS_VALOR_MSK;
    }
    return n;
}

int histograma_comprueba(uintptr_t base) {
    uint32_t id = HISTOGRAMA_REG(base, HISTOGRAMA_ID_OFS);
    if (id == HISTOGRAMA_ID_RESET) {
        return 1;
    } else {
        return -1;
    }
}

uint32_t histograma_ctrl_en(uintptr_t base) {
    return HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS) & HISTOGRAMA_CTRL_EN_MSK;
}

void histograma_pon_ctrl_en(uintptr_t base, uint32_t v) {
    uint32_t control = HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS);
    if (v) {
        HISTOGRAMA_PON(control, HISTOGRAMA_CTRL_EN_POS, 1);
    } else {
        HISTOGRAMA_PON(control, HISTOGRAMA_CTRL_EN_POS, 0);
    }
    HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS) = control;
}

uint32_t histograma_estado_listo(uintptr_t base) {
    return (HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS) & HISTOGRAMA_ESTADO_LISTO_MSK);
}

uint32_t histograma_casillas_valor(uintptr_t base) {
    return HISTOGRAMA_REG(base, HISTOGRAMA_CASILLAS_OFS) & HISTOGRAMA_CASILLAS_VALOR_MSK;
}

uint32_t histograma_dir_valor(uintptr_t base) {
    return (HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS) >> 0) & HISTOGRAMA_DIR_VALOR_MSK;
}

void histograma_pon_dir_valor(uintptr_t base, uint32_t v) {
    HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS) = (HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS) & ~HISTOGRAMA_DIR_VALOR_MSK) | ((v << 0) & HISTOGRAMA_DIR_VALOR_MSK);
}

uint32_t histograma_cuenta_valor(uintptr_t base) {
    return (HISTOGRAMA_REG(base, HISTOGRAMA_CUENTA_OFS) >> 2) & HISTOGRAMA_CASILLAS_VALOR_MSK;
}
