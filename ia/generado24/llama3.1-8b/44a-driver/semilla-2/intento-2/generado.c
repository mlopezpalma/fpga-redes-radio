#include "hdl/44a-ddc/ip/sw/ddc.h"
#include <math.h>

int ddc_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    if (ddc_comprueba(base) == -1 || (f_hz < 0 && f_hz >= fs_hz / 2)) {
        return -1;
    }
    
    uint32_t fcw = (uint32_t)(round(f_hz / fs_hz * 2.0 * 32.0));
    ddc_pon_fcw_valor(base, fcw);
    return fcw;
}

int ddc_perdidas(uintptr_t base) {
    if (ddc_estado_desb(base)) {
        ddc_borra_estado_desb(base);
        return 1;
    }
    return 0;
}
