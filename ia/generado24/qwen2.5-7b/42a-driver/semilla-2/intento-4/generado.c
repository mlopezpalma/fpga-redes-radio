#include <math.h>
#include "mezclador_iq.h"

int mezclador_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    if (fabs(f_hz) >= 0.5 * fs_hz) return -1;
    
    uint32_t fcw = round(f_hz / fs_hz * pow(2, 32));
    if ((fcw & 0x80000000u) != 0) {
        fcw += (1 << 32); // Convertir a complemento a dos
    }
    
    mezclador_iq_pon_fcw_valor(base, fcw);
    mezclador_iq_pon_ctrl_en(base, MEZCLADOR_IQ_PON(MEZCLADOR_IQ_CTRL_EN_MSK, 1));
    
    return 0;
}
