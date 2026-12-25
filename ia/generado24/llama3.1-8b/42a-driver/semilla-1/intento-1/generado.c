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
    mezclador_iq_ctrl_en(base) = 1;
    
    return 0;
}
