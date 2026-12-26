#include "hdl/44a-ddc/ip/sw/ddc.h"
#include <math.h>

int ddc_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    if (ddc_comprueba(base) == -1 || fabs(f_hz) >= fs_hz / 2.0) {
        return -1;
    }
    uint32_t fcw = round(f_hz / fs_hz * (uint32_t)(2147483647));
    DDC_REG(base, DDC_FCW_OFS) = fcw;
    return 0;
}

int ddc_perdidas(uintptr_t base) {
    if (ddc_estado_desb(base)) {
        ddc_borra_estado_desb(base);
        return 1;
    }
    return 0;
}
