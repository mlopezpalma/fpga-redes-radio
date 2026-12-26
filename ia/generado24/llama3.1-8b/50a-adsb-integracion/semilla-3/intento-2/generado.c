#include <stdint.h>
#include "ip/sw/adsb.h"

int adsb_comprueba(uintptr_t base) {
    return ADSB_ID == ADSB_REG(base, ADSB_ID_OFS);
}

uint32_t adsb_umbral_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_UMBRAL_OFS), ADSB_UMBRAL_VALOR_POS);
}

void adsb_pon_umbral_valor(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_UMBRAL_OFS) = ADSB_PON(ADSB_UMBRAL_VALOR_POS, v);
}

uint32_t adsb_ctrl_irq_en(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_CTRL_OFS), ADSB_CTRL_IRQ_EN_POS);
}

void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_CTRL_OFS) = ADSB_PON(ADSB_CTRL_IRQ_EN_POS, v);
}

uint32_t adsb_estado_msg(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_MSG_POS);
}

void adsb_borra_estado_msg(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = 1 << ADSB_ESTADO_MSG_POS;
}

uint32_t adsb_estado_desb(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_DESB_POS);
}

void adsb_borra_estado_desb(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = 1 << ADSB_ESTADO_DESB_POS;
}

uint32_t adsb_ocupacion_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_OCUPACION_OFS), ADSB_OCUPACION_VALOR_POS);
}

int adsb_inicia(uintptr_t base, unsigned umbral) {
    // Comprueba el ID del periférico
    if (!adsb_comprueba(base)) {
        return -1;
    }

    // Escribe UMBRAL en el periférico
    adsb_pon_umbral_valor(base, umbral);

    // Borra MSG y DESB en el periférico
    adsb_borra_estado_msg(base);
    adsb_borra_estado_desb(base);

    // Pone CTRL.IRQ_EN a 1 en el periférico
    adsb_pon_ctrl_irq_en(base, ADSB_CTRL_IRQ_EN_MSK);

    return 0;
}

int adsb_atiende(uintptr_t base) {
    uint32_t estado = adsb_estado_desb(base);
    if (estado & ADSB_ESTADO_DESB_MSK) {
        // Si DESB está a 1 lo borra y devuelve -1
        adsb_borra_estado_desb(base);
        return -1;
    }

    estado = adsb_estado_msg(base);
    if (estado & ADSB_ESTADO_MSG_MSK) {
        // Si MSG está a 1 lo borra y devuelve la OCUPACION del FIFO
        adsb_borra_estado_msg(base);
        return adsb_ocupacion_valor(base);
    }

    // Si no, devuelve 0
    return 0;
}

int main() {
    uint32_t base = 0x10000000; // Dirección del periférico
    unsigned umbral = 78; // Valor de UMBRAL

    adsb_inicia(base, umbral);

    for (int i = 0; i < 10; i++) {
        int resultado = adsb_atiende(base);
        printf("Resultado: %d\n", resultado);
    }

    return 0;
}
