#include <stdint.h>
#include "div.h"

int div_divide(uintptr_t base, uint32_t a, uint32_t b, uint32_t *q, uint32_t *r) {
    // Comprueba el ID del divisor
    if (DIV_REG(base, DIV_ID_OFS) != DIV_ID_RESET) return -1;

    // Escribe el dividendo
    div_pon_dividendo_valor(base, a);

    // Escribe el divisor para iniciar la división
    div_pon_divisor_valor(base, b);

    uint32_t ocupado = 0;
    for (uint32_t i = 0; i < 10000; ++i) { // Límite de iteraciones
        if (!(div_estado_ocupado(base) & DIV_ESTADO_OCUPADO_MSK)) {
            ocupado = 1;
            break;
        }
    }
    if (!ocupado) return -1;

    // Lee el cociente y el resto
    *q = div_cociente_valor(base);
    *r = div_resto_valor(base);

    return 1; // División exitosa
}
