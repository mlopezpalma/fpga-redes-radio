#include <stdint.h>
#include <math.h>

int ecualizacion_comprueba(uintptr_t base) {
    uint32_t id = ECUALIZACION_REG(base, ECUALIZACION_ID_OFS);
    return (id == ECUALIZACION_ID_RESET) ? 0 : -1;
}

void ecualizacion_gamma(uintptr_t base, double g) {
    if (ecualizacion_comprueba(base) != 0)
        return;

    uint32_t modo = ECUALIZACION_CTRL_MODO(ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS));
    ecualizacion_pon_ctrl_modo(base, 1);

    while (ECUALIZACION_ESTADO_LISTO(base) == 0);
    for (uint8_t k = 0; k < 256; k++) {
        uint32_t tabla_dato = round(255 * pow(k / 255.0, g));
        ecualizacion_pon_tabla_dato(base, tabla_dato);
        ecualizacion_dispara_tabla_esc(base);
    }
}

void ecualizacion_automatica(uintptr_t base) {
    uint32_t modo = ECUALIZACION_CTRL_MODO(ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS));
    ecualizacion_pon_ctrl_modo(base, 0);

    ecualizacion_borra_estado_imagen(base);
}
