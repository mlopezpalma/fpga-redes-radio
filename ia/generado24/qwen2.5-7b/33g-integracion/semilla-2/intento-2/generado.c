#include <stdint.h>
#include <math.h>
#include "ecualizacion.h"

int ecualizacion_gamma(uintptr_t base, double g) {
    if (ecualizacion_comprueba(base) != ECUALIZACION_ID_RESET) return -1;

    uint32_t ctrl = ecualizacion_ctrl_modo(base);
    ecualizacion_pon_ctrl_modo(base, ECUALIZACION_PON(ECUALIZACION_CTRL_MODO_MSK, 1)); // CTRL.MODO = 1

    while (!(ecualizacion_estado_listo(base) & ECUALIZACION_ESTADO_LISTO_MSK));

    for (uint32_t k = 0; k < ECUALIZACION_TAMANO; ++k) {
        uint32_t t = round(255.0 * pow(k / 255.0, g));
        ecualizacion_pon_tabla_dir(base, k);
        ecualizacion_pon_tabla_dato(base, (t & ECUALIZACION_TABLA_DATO_MSK) >> ECUALIZACION_TABLA_DATO_POS);
        ecualizacion_pon_tabla_dato(base, t & ECUALIZACION_TABLA_DATO_MSK);
        ecualizacion_dispara_tabla_esc(base);
    }
    return 0;
}

void ecualizacion_automatica(uintptr_t base) {
    uint32_t ctrl = ecualizacion_ctrl_modo(base);
    ecualizacion_pon_ctrl_modo(base, ECUALIZACION_PON(ECUALIZACION_CTRL_MODO_MSK, 0)); // CTRL.MODO = 0

    ecualizacion_borra_estado_imagen(base);
    ecualizacion_pon_tabla_dir(base, 0);

    uint32_t estado = (ecualizacion_estado_listo(base) & ECUALIZACION_ESTADO_LISTO_MSK) | ECUALIZACION_ESTADO_IMAGEN_MSK;
    ecualizacion_pon_tabla_dato(base, (estado & 0xFF00) >> 8);
    ecualizacion_pon_tabla_dato(base, estado & 0x00FF);
    ecualizacion_dispara_tabla_esc(base);

    // Habilitar la interrupción
    ecualizacion_pon_ctrl_irq_en(base, 1);
}
