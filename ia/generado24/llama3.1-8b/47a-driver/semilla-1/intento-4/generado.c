#include "costas.h"

int costas_arranca(uintptr_t base, int qpsk, uint32_t fcw0) {
    if (costas_comprueba(base) == -1) return -1;
    
    costas_pon_ctrl_en(base, 0);
    costas_pon_ctrl_qpsk(base, COSTAS_PON(COSTAS_CTRL_QPSK, qpsk));
    costas_pon_fcw0_valor(base, fcw0);
    costas_pon_ctrl_en(base, 1);
    
    return 0;
}

double costas_desvio_hz(uintptr_t base, double fs_hz) {
    if (fs_hz == 0.0) return 0.0; // evitar división por cero
    
    int32_t frec = costas_frec_valor(base);
    uint64_t producto = (uint64_t)frec * UINT32_C(1 << 32);
    double resultado = ((double)producto) / fs_hz;
    
    return resultado;
}
