#include <stdint.h>
#include <stdbool.h>

#define CASILLAS 1024

int hist_borra(uintptr_t base) {
    uint32_t iteraciones = 0;
    while (iteraciones++ < 1000) { // Límite de iteraciones
        uint32_t ctrl = HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS);
        if ((ctrl & HISTOGRAMA_CTRL_EN_MSK) == 0) {
            break;
        }
        uint32_t estado = HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS);
        if (estado & HISTOGRAMA_ESTADO_LISTO_MSK) {
            break;
        }
    }
    histograma_pon_ctrl_en(base, 0); // Pone EN a 0
    histograma_pon_ctrl_en(base, 1); // Pone EN a 1
    while (!(HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS) & HISTOGRAMA_ESTADO_LISTO_MSK)) {
        // Espera a que ESTADO.LISTO valga 1
    }
    return iteraciones;
}

int hist_lee(uintptr_t base, uint32_t *cuentas, int n) {
    if (HISTOGRAMA_REG(base, HISTOGRAMA_ID_OFS) != HISTOGRAMA_ID_RESET) {
        return -1; // ID incorrecto
    }
    if (n > CASILLAS) {
        return -2; // n supera el número máximo de casillas
    }
    for (int i = 0; i < n; ++i) {
        uint32_t dir = HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS);
        histograma_pon_dir_valor(base, dir);
        cuentas[i] = HISTOGRAMA_REG(base, HISTOGRAMA_CUENTA_OFS);
    }
    return n;
}

uint32_t histograma_ctrl_en(uintptr_t base) {
    uint32_t ctrl = HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS);
    if ((ctrl & HISTOGRAMA_CTRL_EN_MSK) == 0) {
        return 0;
    }
    return 1;
}

void histograma_pon_ctrl_en(uintptr_t base, uint32_t v) {
    HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS) = HISTOGRAMA_PON(HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS), v);
}

uint32_t histograma_estado_listo(uintptr_t base) {
    uint32_t estado = HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS);
    return (estado & HISTOGRAMA_ESTADO_LISTO_MSK) ? 1 : 0;
}

uint32_t histograma_casillas_valor(uintptr_t base) {
    uint32_t casillas = HISTOGRAMA_REG(base, HISTOGRAMA_CASILLAS_OFS);
    return (casillas & HISTOGRAMA_CASILLAS_VALOR_MSK);
}

uint32_t histograma_dir_valor(uintptr_t base) {
    uint32_t dir = HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS);
    return (dir & HISTOGRAMA_DIR_VALOR_MSK);
}

void histograma_pon_dir_valor(uintptr_t base, uint32_t v) {
    HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS) = HISTOGRAMA_PON(HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS), v);
}

uint32_t histograma_cuenta_valor(uintptr_t base) {
    uint32_t cuenta = HISTOGRAMA_REG(base, HISTOGRAMA_CUENTA_OFS);
    return (cuenta & HISTOGRAMA_CUENTA_VALOR_MSK);
}
