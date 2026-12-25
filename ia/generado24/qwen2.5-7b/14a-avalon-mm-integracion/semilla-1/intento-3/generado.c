#include <stdint.h>

int div_divide(uintptr_t base, uint32_t a, uint32_t b, uint32_t *q, uint32_t *r) {
    // Verificar el ID del divisor
    if (DIV_CAMPO(DIV_REG(base, DIV_ID_OFS), DIV_ID_POS) != 14A00100u / (1 << DIV_ID_POS)) {
        return 0;
    }

    // Escribir el dividendo
    div_pon_dividendo_valor(base, a);

    // Escribir el divisor y lanzar la división
    div_pon_divisor_valor(base, b);
    
    int iteraciones = 0;
    while (DIV_CAMPO(DIV_REG(base, DIV_ESTADO_OFS), DIV_ESTADO_OCUPADO_POS) == 1 && iteraciones < 100) {
        ++iteraciones;
    }
    
    if (iteraciones >= 100) {
        return -1;
    }

    // Leer el cociente y el resto
    *q = div_cociente_valor(base);
    *r = div_resto_valor(base);

    return 1;
}
