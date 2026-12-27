#include <math.h>
#include "ecualizacion.h"

int ecualizacion_gamma(uintptr_t base, double g) {
    /* Comprueba el registro ID */
    if (ecualizacion_comprueba(base) != 0) {
        return -1; /* No es una ecualización de esta versión */
    }

    /* Pone CTRL.MODO a 1 (tabla cargada) */
    uint32_t modo = ecualizacion_ctrl_modo(base);
    ecualizacion_pon_ctrl_modo(base, modo | ECUALIZACION_CTRL_MODO_MSK);

    /* Espera a que ESTADO.LISTO valga 1 */
    while (!ecualizacion_estado_listo(base)) {
        /* Hacer algo mientras se espera... */
    }

    /* Escribe las 256 casillas de la tabla con T(k) = round(255·(k/255)^g) */
    for (uint8_t k = 0; k < 256u; k++) { // Cambiar a uint16_t
        uint32_t dato = round(255.0 * pow((double)(k / 255), g));
        ecualizacion_pon_tabla_dato(base, dato);
        ecualizacion_dispara_tabla_esc(base); /* Pulsa el registro TABLA */
    }

    return 0;
}

void ecualizacion_automatica(uintptr_t base) {
    /* Vuelve a CTRL.MODO = 0 */
    uint32_t modo = ecualizacion_ctrl_modo(base);
    ecualizacion_pon_ctrl_modo(base, modo & ~ECUALIZACION_CTRL_MODO_MSK);

    /* Borra ESTADO.IMAGEN escribiendo 1 */
    ecualizacion_borra_estado_imagen(base);

    /* Habilita la interrupción */
    uint32_t irq_en = ecualizacion_ctrl_irq_en(base);
    ecualizacion_pon_ctrl_irq_en(base, irq_en | ECUALIZACION_CTRL_IRQ_EN_MSK);
}
