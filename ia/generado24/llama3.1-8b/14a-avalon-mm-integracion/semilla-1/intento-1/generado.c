#include "div.h"
#include <stdint.h>
#include <stdbool.h>

int div_divide(uintptr_t base, uint32_t a, uint32_t b, uint32_t *q, uint32_t *r) {
    // Comprueba el ID
    if (DIV_REG(base, DIV_ID_OFS) != DIV_ID_RESET) {
        return -1;
    }

    // Escribe dividendo
    DIV_REG(base, DIV_DIVIDENDO_OFS) = a;

    // Escribe divisor y lanza la división
    DIV_REG(base, DIV_DIVISOR_OFS) = b;

    int iteraciones = 0;
    while (true) {
        uint32_t estado = DIV_CAMPO(DIV_REG(base, DIV_ESTADO_OFS), DIV_ESTADO_OCUPADO_POS);

        if (iteraciones > 100000) { // Límite de iteraciones
            return -1;
        }

        if (estado == 0u) {
            break; // La división está completa
        }

        iteraciones++;
    }

    // Lee cociente y resto
    *q = DIV_CAMPO(DIV_REG(base, DIV_COCIENTE_OFS), DIV_ESTADO_OCUPADO_POS);
    *r = DIV_CAMPO(DIV_REG(base, DIV_RESTO_OFS), DIV_ESTADO_OCUPADO_POS);

    return (*b == 0u) ? 1 : 0;
}
