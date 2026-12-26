#include <stdint.h>
#include "div.h"

int div_divide(uintptr_t base, uint32_t a, uint32_t b, uint32_t *q, uint32_t *r) {
    // Comprueba si el divisor está presente en la base proporcionada.
    if (div_comprueba(base) != 1) return -1;

    // Escribe el dividendo.
    div_pon_dividendo_valor(base, a);

    // Escribe el divisor para iniciar la división.
    div_pon_divisor_valor(base, b);
    
    uint32_t ocupado = div_estado_ocupado(base);
    for (int i = 0; i < 10000; ++i) { // Límite de iteraciones
        if (!ocupado) {
            break;
        }
        ocupado = div_estado_ocupado(base);
    }

    if (ocupado) return -1; // Si se agotan las iteraciones, la división no fue exitosa.

    *q = div_cociente_valor(base); // Lee el cociente.
    *r = div_resto_valor(base);    // Lee el resto.

    return 1; // División exitosa.
}
