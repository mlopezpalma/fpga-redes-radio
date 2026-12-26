#include <stdint.h>
#include <stdio.h>

#define ADSB_TAMANO 0x20u
#define ADSB_ID 0x50A00100u

// Funciones para interactuar con el dispositivo ADSB
int adsb_comprueba(uintptr_t base) {
    return ADSB_REG(base, ADSB_ID_OFS) == ADSB_ID ? 0 : -1;
}

uint32_t adsb_umbral_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_UMBRAL_OFS), ADSB_UMBRAL_VALOR_MSK);
}

void adsb_pon_umbral_valor(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_UMBRAL_OFS) = ADSB_PON(ADSB_UMBRAL_VALOR_MSK, v);
}

uint32_t adsb_ctrl_irq_en(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_CTRL_OFS), ADSB_CTRL_IRQ_EN_MSK);
}

void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_CTRL_OFS) = ADSB_PON(ADSB_CTRL_IRQ_EN_MSK, v);
}

uint32_t adsb_estado_msg(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_MSG_MSK);
}

void adsb_borra_estado_msg(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_PON(ADSB_ESTADO_MSG_MSK, 1);
}

uint32_t adsb_estado_desb(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_ESTADO_OFS), ADSB_ESTADO_DESB_MSK);
}

void adsb_borra_estado_desb(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) = ADSB_PON(ADSB_ESTADO_DESB_MSK, 1);
}

uint32_t adsb_ocupacion_valor(uintptr_t base) {
    return ADSB_CAMPO(ADSB_REG(base, ADSB_OCUPACION_OFS), ADSB_OCUPACION_VALOR_MSK);
}

// Funciones para la interrupción
int adsb_inicia(uintptr_t base, unsigned umbral) {
    if (adsb_comprueba(base) != 0) return -1;
    
    uint32_t id = ADSB_REG(base, ADSB_ID_OFS);
    if (id != ADSB_ID_RESET) return -1;

    adsb_pon_umbral_valor(base, umbral);
    adsb_pon_ctrl_irq_en(base, 1);

    return 0;
}

int adsb_atiende(uintptr_t base) {
    uint32_t desb = adsb_estado_desb(base);
    if (desb & ADSB_ESTADO_DESB_MSK) {
        adsb_borra_estado_desb(base);
        return -1;
    }

    uint32_t msg = adsb_estado_msg(base);
    if (msg & ADSB_ESTADO_MSG_MSK) {
        adsb_borra_estado_msg(base);
        return adsb_ocupacion_valor(base);
    }

    return 0;
}

// Función de prueba
int main() {
    uintptr_t base = (uintptr_t)0x12345678; // Simulación del mapeo
    unsigned umbral = 0x78;

    if (adsb_inicia(base, umbral)) {
        printf("Iniciación fallida.\n");
        return -1;
    }

    int ocupacion = adsb_atiende(base);
    if (ocupacion >= 0) {
        printf("Ocupación del FIFO: %d\n", ocupacion);
    } else {
        printf("Interrupción atendida.\n");
    }

    return 0;
}
