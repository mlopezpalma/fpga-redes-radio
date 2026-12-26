#include "hdl/47a-costas/ip/sw/costas.h"

int costas_arranca(uintptr_t base, int qpsk, uint32_t fcw0) {
    if (costas_comprueba(base) == -1) return -1;
    
    REG(COSTAS_CTRL_OFS) = 0;
    REG(COSTAS_FCW0_OFS) = fcw0;
    REG(COSTAS_CTRL_OFS) |= COSTAS_PON(COSTAS_CTRL_QPSK_POS, qpsk);
    REG(COSTAS_CTRL_OFS) |= COSTAS_PON(COSTAS_CTRL_EN_POS, 1);
    
    return 0;
}

double costas_desvio_hz(uintptr_t base, double fs_hz) {
    uint32_t frec_valor = costas_frec_valor(base);
    if (fs_hz == 0.0) {
        // Error: división por cero
        return -1.0; // o cualquier otro valor que sea adecuado para tu aplicación
    }
    
    return ((double)frec_valor * fs_hz) / (1 << 32);
}
