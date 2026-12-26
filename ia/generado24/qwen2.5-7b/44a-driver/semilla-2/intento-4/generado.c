#include <stdint.h>
#include <math.h>

int ddc_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    if (ddc_comprueba(base) == -1 || fabs(f_hz) >= 0.5 * fs_hz) {
        return -1;
    }
    uint32_t fcw = round(f_hz / fs_hz * 4294967296.0);
    ddc_pon_fcw_valor(base, fcw);
    return 0;
}

int ddc_perdidas(uintptr_t base) {
    uint32_t estado = DDC_REG(base, DDC_ESTADO_OFS);
    if (DDC_CAMPO(estado, DDC_ESTADO_DESB_POS) & DDC_ESTADO_DESB_MSK) {
        ddc_borra_estado_desb(base);
        return 1;
    }
    return 0;
}
