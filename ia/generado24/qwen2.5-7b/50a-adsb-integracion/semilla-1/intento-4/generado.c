#include <stdint.h>
#include <stddef.h>

int adsb_inicia(uintptr_t base, unsigned umbral) {
    if (ADSB_ID == ADSB_REG(base, ADSB_ID_OFS)) { // Comprueba el ID
        uint32_t val = umbral;
        adsb_pon_umbral_valor(base, val);
        adsb_borra_estado_msg(base); // Borra MSG
        adsb_borra_estado_desb(base); // Borra DESB
        adsb_pon_ctrl_irq_en(base, 1); // Pone CTRL.IRQ_EN a 1
        return 0;
    }
    return -1; // ID incorrecto
}

int adsb_atiende(uintptr_t base) {
    uint32_t estado = ADSB_REG(base, ADSB_ESTADO_OFS);
    if (ADSB_CAMPO(estado, ADSB_ESTADO_DESB_MSK)) { // Si DESB está a 1
        adsb_borra_estado_desb(base); // Borra DESB
        return -1;
    }
    if (ADSB_CAMPO(estado, ADSB_ESTADO_MSG_MSK)) { // Si MSG está a 1
        uint32_t ocupacion = adsb_ocupacion_valor(base);
        adsb_borra_estado_msg(base); // Borra MSG
        return ocupacion; // Devuelve la OCUPACION del FIFO
    }
    return 0; // No hay nada que hacer
}

uint32_t adsb_umbral_valor(uintptr_t base) {
    return ADSB_REG(base, ADSB_UMBRAL_OFS);
}

void adsb_pon_umbral_valor(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_UMBRAL_OFS) = v;
}

uint32_t adsb_ctrl_irq_en(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_CTRL_OFS), ADSB_CTRL_IRQ_EN_MSK);
}

void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_CTRL_OFS) = ADSB_PON(ADSB_REG(base, ADSB_CTRL_OFS), 1 << ADSB_CTRL_IRQ_EN_POS);
}

uint32_t adsb_estado_msg(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_MSG_MSK);
}

void adsb_borra_estado_msg(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_PON(ADSB_REG(base, ADSB_ESTADO_OFS), 1 << ADSB_ESTADO_MSG_POS);
}

uint32_t adsb_estado_desb(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_DESB_MSK);
}

void adsb_borra_estado_desb(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_PON(ADSB_REG(base, ADSB_ESTADO_OFS), 1 << ADSB_ESTADO_DESB_POS);
}

uint32_t adsb_ocupacion_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_OCUPACION_OFS), ADSB_OCUPACION_VALOR_MSK);
}
