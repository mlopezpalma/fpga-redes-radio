#include "costas.h"

int costas_arranca(uintptr_t base, int qpsk, uint32_t fcw0) {
    if (costas_comprueba(base) == -1) return -1;
    
    costas_pon_ctrl_en(base, 0);
    costas_pon_ctrl_qpsk(base, qpsk ? COSTAS_CTRL_QPSK_MSK : 0);
    costas_pon_fcw0_valor(base, fcw0);
    costas_pon_ctrl_en(base, COSTAS_CTRL_EN_MSK);
    
    return 0;
}

double costas_desvio_hz(uintptr_t base, double fs_hz) {
    uint32_t frec = costas_frec_valor(base);
    return (frec * fs_hz) / 4294967296.0;
}
