#include <math.h>
#include "ecualizacion.h"

int ecualizacion_gamma(uintptr_t base, double g) {
    if (ecualizacion_comprueba(base) != ECUALIZACION_ID_RESET) return -1;

    uint32_t ctrl = ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS);
    ctrl |= ECUALIZACION_PON(ECUALIZACION_CTRL_MODO_MSK, 1);
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = ctrl;
    
    while (!(ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS) & ECUALIZACION_PON(ECUALIZACION_ESTADO_LISTO_MSK, 1)));

    for (uint32_t k = 0; k < ECUALIZACION_TAMANO; ++k) {
        uint8_t t = round(255.0 * pow(k / 255.0, g));
        ECUALIZACION_pon_tabla_dir(base, k);
        ECUALIZACION_pon_tabla_dato(base, (t << 8) & ECUALIZACION_TABLA_DATO_MSK);
        ECUALIZACION_dispara_tabla_esc(base);
    }
    
    return 0;
}

void ecualizacion_automatica(uintptr_t base) {
    uint32_t ctrl = ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS);
    ctrl &= ~ECUALIZACION_PON(ECUALIZACION_CTRL_MODO_MSK, 1);
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = ctrl;
    
    ECUALIZACION_pon_tabla_dir(base, 0);
    ECUALIZACION_pon_tabla_dato(base, 0);
    ECUALIZACION_dispara_tabla_esc(base);

    uint32_t estado = ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS);
    estado |= ECUALIZACION_PON(ECUALIZACION_ESTADO_IMAGEN_MSK, 1);
    ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS) = estado;

    uint32_t ctrl_irq = ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS);
    ctrl_irq |= ECUALIZIZACION_PON(ECUALIZACION_CTRL_IRQ_EN_MSK, 1);
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = ctrl_irq;
}
