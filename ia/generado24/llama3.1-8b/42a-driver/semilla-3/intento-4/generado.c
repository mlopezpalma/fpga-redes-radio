#include "hdl/42a-mezclador-iq/ip/sw/mezclador_iq.h"
#include <stdlib.h>
#include <math.h>

int mezclador_sintoniza(uintptr_t base, double f_hz, double fs_hz) {
    int resultado = -1;
    
    if (mezclador_iq_comprueba(base) == 0 && fabs(f_hz) < fs_hz / 2.0) {
        uint64_t fcw = round(f_hz / fs_hz * (uint64_t)(1 << 32));
        
        if (f_hz < 0)
            fcw += 1ULL << 31;
        
        mezclador_iq_pon_fcw_valor(base, (uint32_t)fcw);
        mezclador_iq_pon_ctrl_en(base, 1);
        
        resultado = 0;
    }
    
    return resultado;
}
