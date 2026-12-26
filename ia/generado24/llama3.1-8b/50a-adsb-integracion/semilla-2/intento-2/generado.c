#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// Incluye la cabecera generada ip/sw/adsb.h
#include "ip/sw/adbs.h"

int adsb_comprueba(uintptr_t base) {
    uint32_t id = ADSB_REG(base, ADSB_ID_OFS);
    return (id == ADSB_ID_RESET) ? 0 : -1;
}

uint32_t adsb_umbral_valor(uintptr_t base) {
    uint32_t umbral = ADSB_REG(base, ADSB_UMBRAL_OFS);
    return ADSB_CAMPO(umbral, ADSB_UMBRAL);
}

void adsb_pon_umbral_valor(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_UMBRAL_OFS) = ADSB_PON(ADSB_UMBRAL, v);
}

uint32_t adsb_ctrl_irq_en(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_CTRL_OFS), ADSB_CTRL_IRQ_EN);
}

void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_CTRL_OFS) = ADSB_PON(ADSB_CTRL_IRQ_EN, v);
}

uint32_t adsb_estado_msg(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_MSG);
}

void adsb_borra_estado_msg(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = 1 << ADSB_ESTADO_MSG_POS;
}

uint32_t adsb_estado_desb(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_DESB);
}

void adsb_borra_estado_desb(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = 1 << ADSB_ESTADO_DESB_POS;
}

uint32_t adsb_ocupacion_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_OCUPACION_OFS), ADSB_OCUPACION);
}

int adsb_inicia(uintptr_t base, unsigned umbral) {
    // Comprueba el ID del periférico
    if (adsb_comprueba(base)) return -1;

    // Escribe UMBRAL con valor de entrada
    adsb_pon_umbral_valor(base, umbral);

    // Borra MSG y DESB
    adsb_borra_estado_msg(base);
    adsb_borra_estado_desb(base);

    // Pone CTRL.IRQ_EN a 1
    adsb_pon_ctrl_irq_en(base, 1);

    return 0;
}

int adsb_atiende(uintptr_t base) {
    // Si DESB está a 1 lo borra y devuelve -1
    if (adsb_estado_desb(base)) {
        adsb_borra_estado_desb(base);
        return -1;
    }

    // Si MSG está a 1 lo borra y devuelve la OCUPACION del FIFO (mensajes que quedan por leer)
    if (adsb_estado_msg(base)) {
        adsb_borra_estado_msg(base);
        return adsb_ocupacion_valor(base);
    }

    // Si no, devuelve 0
    return 0;
}

int main() {
    // Simula el mapa con un vector de tamaño ADSB_TAMANO
    uint32_t base = (uintptr_t)malloc(ADSB_TAMANO);

    // Inicializa los campos del periférico
    adsb_inicia(base, ADSB_UMBRAL_RESET);

    // Simula interrupciones y llama a adsb_atiende()
    for (int i = 0; i < 10; i++) {
        int result = adsb_atiende(base);
        printf("Interrupción %d: resultado = %d\n", i, result);
    }

    // Liberar memoria
    free(base);

    return 0;
}
