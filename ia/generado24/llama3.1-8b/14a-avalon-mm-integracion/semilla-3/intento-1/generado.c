#include "div.h"

int div_divide(uintptr_t base, uint32_t a, uint32_t b, uint32_t *q, uint32_t *r) {
    // Comprueba si es un div correcto
    if (DIV_ID != DIV_REG(base, DIV_ID_OFS)) {
        return -1;
    }

    // Escribe el dividendo
    DIV_PON(DIV_DIVIDENDO_OFS, a);
    DIV_REG(base, DIV_DIVIDENDO_OFS);

    // Escribe el divisor y lanza la división
    DIV_PON(DIV_DIVISOR_OFS, b);
    DIV_REG(base, DIV_DIVISOR_OFS);

    int iteraciones = 0;
    while (1) {
        // Espera a que OCUPADO baje con un límite de iteraciones
        if (DIV_CAMPO(DIV_ESTADO_OFS, DIV_ESTADO_OCUPADO_POS) == 0 && iteraciones < 10000) {
            break;
        }
        iteraciones++;
    }

    // Lee el cociente y resto
    *q = DIV_COCIENTE Valor(base);
    *r = DIV_RESTO Valor(base);

    return (b == 0) ? -1 : 0;
}
