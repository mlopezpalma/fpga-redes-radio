#include "costas.h"

int costas_arranca(uintptr_t base, int qpsk, uint32_t fcw0) {
    if (costas_comprueba(base)) return -1;
    COSTAS_REG(base, CTRL) = 0;
    COSTAS_REG(base, CTRL) |= COSTAS_PON(CTRL, qpsk);
    COSTAS_REG(base, FCW0) = fcw0;
    COSTAS_REG(base, CTRL) |= (1 << CTRL_EN_POS);
    return 0;
}

double costas_desvio_hz(uintptr_t base, double fs_hz) {
    int32_t frec_val = COSTAS_REG(base, FREC);
    return ((double)frec_val * fs_hz) / (1 << 32);
}
