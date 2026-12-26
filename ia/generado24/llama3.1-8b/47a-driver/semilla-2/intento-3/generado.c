#include "costas.h"

int costas_arranca(uintptr_t base, int qpsk, uint32_t fcw0) {
    if (costas_comprueba(base)) return -1;
    COSTAS_REG(base, CTRL_OFS) = 0;
    COSTAS_REG(base, CTRL_OFS) |= (COSTAS_CTRL_QPSK_MSK << COSTAS_CTRL_QPSK_POS);
    COSTAS_REG(base, FCW0_OFS) = fcw0;
    COSTAS_REG(base, CTRL_OFS) |= (1 << COSTAS_CTRL_EN_POS);
    return 0;
}

double costas_desvio_hz(uintptr_t base, double fs_hz) {
    int32_t frec_val = COSTAS_REG(base, FREC_OFS);
    if (frec_val == (int32_t)(-1)) { // si FREC_OFS es -1, no hay valor
        return 0;
    }
    return ((double)frec_val * fs_hz) / (1 << 32);
}
