#include <stdint.h>
#include "mezclador_iq.h"
#include <stdlib.h>
#include <math.h>

int mezclador_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    if (mezclador_iq_comprueba(base) == -1 || fabs(f_hz) >= fs_hz / 2.0) {
        return -1;
    }

    uint32_t fcw = (uint32_t)(round(f_hz / fs_hz * (double)1e9));
    if (f_hz < 0) {
        fcw |= (1 << 31);
    }
    mezclador_iq_pon_fcw_valor(base, fcw);
    mezclador_iq_pon_ctrl_en(base, 1);

    return 0;
}
