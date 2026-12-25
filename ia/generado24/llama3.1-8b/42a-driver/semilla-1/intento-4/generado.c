#include "mezclador_iq.h"

int mezclador_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    if (f_hz < -fs_hz/2 || f_hz > fs_hz/2) {
        return -1;
    }
    
    uint32_t fcw = (uint32_t)((f_hz / fs_hz) * 0x100000000);
    if (f_hz < 0) {
        fcw |= 0x80000000; // Complemento a dos de 32 bits
    }
    
    mezclador_iq_pon_fcw_valor(base, fcw);
    MEZCLADOR_IQ_REG(base, MEZCLADOR_IQ_CTRL_OFS) = MEZCLADOR_IQ_PON(MEZCLADOR_IQ_CTRL_EN_POS, 1) | MEZCLADOR_IQ_PON(MEZCLADOR_IQ_CTRL_EN_MSK, 0);
    
    return 0;
}
