#include <stdint.h>
#include <math.h>

int mezclador_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    if (fabs(f_hz) >= 0.5 * fs_hz) return -1;
    
    uint32_t fcw = round(f_hz / fs_hz * 4294967296.0); // 2^32
    mezclador_iq_pon_fcw_valor(base, fcw);
    mezclador_iq_pon_ctrl_en(base, 1);
    
    return 0;
}
