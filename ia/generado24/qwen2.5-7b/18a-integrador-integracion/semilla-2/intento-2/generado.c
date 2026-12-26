#include <stdint.h>
#include "integrador.h"

int integ_inicia(uintptr_t base, int restar) {
    // Comprueba el ID
    if (INTEGRADOR_REG(base, INTEGRADOR_ID_OFS) != INTEGRADOR_ID_RESET) {
        return -1;
    }

    // Borra el acumulador
    uint32_t estado = INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS);
    if ((estado & INTEGRADOR_ESTADO_SAT_MSK) == 0) { // No está saturado
        integrador_pon_ctrl_en(base, 1); // Habilita el EN (activa la operación)
        int32_t valor_acum = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
        if (!restar) {
            valor_acum += 1; // Si no se debe restar, incrementamos en lugar de decrementar
        } else {
            valor_acum -= 1; // Decrementamos el acumulador
        }
        INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS) = (uint32_t)valor_acum;
        integrador_pon_ctrl_en(base, 0); // Deshabilita el EN (termina la operación)
    }

    // Fija RESTA
    uint32_t ctrl = INTEGRADOR_REG(base, INTEGRADOR_CTRL_OFS);
    if (restar) {
        integrador_pon_ctrl_resta(base, 1);
        if ((ctrl & INTEGRADOR_CTRL_RESTA_MSK) == 0) { // Si no estaba en RESTA
            integrador_pon_ctrl_en(base, 1); // Habilita el EN (activa la operación)
        }
    } else {
        if ((ctrl & INTEGRADOR_CTRL_RESTA_MSK) == 0) { // Si no estaba en RESTA
            integrador_pon_ctrl_en(base, 1); // Habilita el EN (activa la operación)
            uint32_t valor_acum = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
            if ((valor_acum & 0x10000) != 0) { // Si el bit más significativo está seteado
                integrador_pon_ctrl_resta(base, 1); // Fija RESTA
            }
        }
    }

    // Borra SATURO y habilita la interrupción
    estado = INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS);
    if ((estado & INTEGRADOR_ESTADO_SAT_MSK) != 0) {
        integrador_pon_ctrl_irq_en(base, 1); // Habilita la interrupción
        integrador_borra_estado_saturo(base); // Borra SATURO
    }

    return 0;
}

int32_t integ_lee(uintptr_t base) {
    int32_t valor = INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS);
    if ((valor & 0x10000) != 0) { // Si el bit más significativo está seteado
        return -0x1FFFFF; // Saturación en negativo
    } else {
        return valor;
    }
}

int integ_saturo(uintptr_t base) {
    uint32_t estado = INTEGRADOR_REG(base, INTEGRADOR_ESTADO_OFS);
    if ((estado & INTEGRADOR_ESTADO_SAT_MSK) != 0) { // Si está saturado
        return (uint32_t)(INTEGRADOR_REG(base, INTEGRADOR_ACUM_OFS) & 0x1FFFFF); // Devuelve el valor del acumulador sin signo
    } else {
        return 0; // No está saturado
    }
}
