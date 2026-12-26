#include <stdint.h>
#include <stdio.h>

// Definición de las funciones según la cabecera ip/sw/adsb.h

int adsb_comprueba(uintptr_t base) {
    return ADSB_REG(base, ADSB_ID_OFS) == ADSB_ID_RESET;
}

uint32_t adsb_umbral_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_UMBRAL_OFS), ADSB_UMBRAL_VALOR_MSK);
}

void adsb_pon_umbral_valor(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_UMBRAL_OFS) = ADSB_PON(ADSB_REG(base, ADSB_UMBRAL_OFS), v);
}

uint32_t adsb_ctrl_irq_en(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_CTRL_OFS), ADSB_CTRL_IRQ_EN_MSK);
}

void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_CTRL_OFS) = ADSB_PON(ADSB_REG(base, ADSB_CTRL_OFS), v);
}

uint32_t adsb_estado_msg(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_MSG_MSK);
}

void adsb_borra_estado_msg(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_PON(ADSB_REG(base, ADSB_ESTADO_OFS), 1u);
}

uint32_t adsb_estado_desb(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_DESB_MSK);
}

void adsb_borra_estado_desb(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_PON(ADSB_REG(base, ADSB_ESTADO_OFS), 2u);
}

uint32_t adsb_ocupacion_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_OCUPACION_OFS), ADSB_OCUPACION_VALOR_MSK);
}

int adsb_inicia(uintptr_t base, unsigned umbral) {
    if (adsb_comprueba(base)) {
        uint32_t id = ADSB_REG(base, ADSB_ID_OFS);
        if (id == ADSB_ID_RESET) {
            adsb_pon_umbral_valor(base, umbral);
            adsb_pon_ctrl_irq_en(base, 1u); // Habilitar IRQ
            adsb_borra_estado_msg(base);   // Borra el mensaje pendiente si lo hay
            adsb_borra_estado_desb(base);  // Borra el desbordamiento si lo hay
        }
    }
    return id == ADSB_ID_RESET ? 0 : -1;
}

int adsb_atiende(uintptr_t base) {
    uint32_t estado = ADSB_REG(base, ADSB_ESTADO_OFS);
    if (ADSB_CAMPO(estado, ADSB_ESTADO_DESB_MSK)) {
        adsb_borra_estado_desb(base);
        return -1;
    } else if (ADSB_CAMPO(estado, ADSB_ESTADO_MSG_MSK)) {
        adsb_borra_estado_msg(base);
        return adsb_ocupacion_valor(base);
    }
    return 0;
}
