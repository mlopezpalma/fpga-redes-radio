#include "ecualizacion.h"
#include <math.h>

int ecualizacion_gamma(uintptr_t base, double g) {
    int ret = ecualizacion_comprueba(base);
    if (ret != 0) {
        uint32_t modo_reg = ECUALIZACION_Reg(base, ECUALIZACION_CTRL_OFS);
        modo_reg = ECUALIZACION_PON(modo_reg, ECUALIZACION_CAMPO(modo_reg, ECUALIZACION_CTRL_MODO_MSK), 1);
        ECUALIZACION_ Pon_ctrl_modo(base, modo_reg);
        
        while (!(ECUALIZACION_Reg(base, ECUALIZACION_ESTADO_OFS) & ECUALIZACION_CAMPO(0x2u, ECUALIZACION_ESTADO_LISTO_MSK))) {
            // Espera a que ESTADO.LISTO valga 1
        }
        
        for (uint32_t k = 0; k < ECUALIZACION_TAMANO; ++k) {
            uint32_t t = round(255.0 * pow(k / 255.0, g));
            t = (t << 8) | ((t >> 8) & 0xFF);
            ECUALIZACION_ Pon_tabla_dir(base, k);
            ECUALIZACION_ Pon_tabla_dato(base, t);
            ECUALIZACION_Dispara_tabla_esc(base);
        }
    }
    return ret;
}

void ecualizacion_automatica(uintptr_t base) {
    uint32_t modo_reg = ECUALIZACION_Reg(base, ECUALIZACION_CTRL_OFS);
    modo_reg = ECUALIZACION_PON(modo_reg, ECUALIZACION_CAMPO(modo_reg, ECUALIZACION_CTRL_MODO_MSK), 0);
    ECUALIZACION_ Pon_ctrl_modo(base, modo_reg);
    
    ECUALIZACION_Borra_estado_imagen(base);
    uint32_t estado_reg = ECUALIZACION_Reg(base, ECUALIZACION_ESTADO_OFS);
    estado_reg |= (1u << ECUALIZACION_CAMPO(0x1u, ECUALIZACION_ESTADO_IMAGEN_MSK));
    ECUALIZACION_Reg(base, ECUALIZACION_ESTADO_OFS) = estado_reg;
}
