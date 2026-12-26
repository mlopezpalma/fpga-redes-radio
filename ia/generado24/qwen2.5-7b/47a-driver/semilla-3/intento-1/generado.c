#include "costas.h"

int costas_arranca(uintptr_t base, int qpsk, uint32_t fcw0) {
    if (costas_comprueba(base) != COSTAS_ID_RESET) return -1;
    
    costas_pon_ctrl_en(base, 0);
    costas_pon_ctrl_qpsk(base, qpsk ? 1 : 0);
    costas_pon_fcw0_valor(base, fcw0);
    costas_pon_ctrl_en(base, 1);
    
    return 0;
}

double costas_desvio_hz(uintptr_t base, double fs_hz) {
    uint32_t frec = costas_frec_valor(base);
    return (frec * fs_hz) / 4294967296.0;
}
