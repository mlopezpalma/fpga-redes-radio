#include "div.h"

int div_divide(uintptr_t base, uint32_t a, uint32_t b, uint32_t *q, uint32_t *r) {
    // Comprueba si es una div de esta versión
    if (div_comprueba(base) == -1) {
        return -1;
    }

    // Escribe DIVIDENDO
    div_pon_dividendo_valor(base, a);

    // Escribe DIVISOR y lanza la división
    div_pon_divisor_valor(base, b);

    uint32_t iteraciones = 0; // Límite de iteraciones para esperar a que OCUPADO baje
    while (DIV_CAMPO(div_estado_ocupado(base), DIV_ESTADO_OCUPADO) == 1 && iteraciones < 1000000) {
        iteraciones++;
    }
    if (iteraciones >= 1000000) { // Si se agotan las iteraciones, devuelve -1
        return -1;
    }

    // Lee COCIENTE y RESTO
    *q = div_cociente_valor(base);
    *r = div_resto_valor(base);

    // Devuelve 1 si la división fue entre cero y 0 si no
    if (DIV_CAMPO(div_estado_ocupado(base), DIV_ESTADO_POR_CERO) == 1) {
        return 1;
    } else {
        return 0;
    }
}
