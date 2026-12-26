#include <stdint.h>
#include <math.h>
#include <stdio.h>

#define NEURONA_ID 0x51A00100u
#define M0_VALOR_POS 0u
#define M0_VALOR_MSK 0x0000FFFFu
#define DESP_VALOR_POS 0u
#define DESP_VALOR_MSK 0x0000003Fu
#define CTRL_IRQ_EN_POS 0u
#define CTRL_IRQ_EN_MSK 0x00000001u
#define ESTADO_Y_POS 0u
#define ESTADO_DESB_POS 1u
#define OCUPACION_VALOR_POS 0u

int neurona_comprueba(uintptr_t base) {
    uint32_t id = NEURONA_REG(base, NEURONA_ID_OFS);
    return (id == NEURONA_ID_RESET) ? 0 : -1;
}

uint32_t neurona_m0_valor(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_M0_OFS), M0_VALOR_POS);
}

void neurona_pon_m0_valor(uintptr_t base, uint32_t v) {
    NEURONA_REG(base, NEURONA_M0_OFS) = NEURONA_PON(M0_VALOR_POS, v);
}

uint32_t neurona_desp_valor(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_DESP_OFS), DESP_VALOR_POS);
}

void neurona_pon_desp_valor(uintptr_t base, uint32_t v) {
    if (v < 1 || v > 63) {
        // Error: desp fuera de rango
        return;
    }
    NEURONA_REG(base, NEURONA_DESP_OFS) = NEURONA_PON(DESP_VALOR_POS, v);
}

uint32_t neurona_ctrl_irq_en(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_CTRL_OFS), CTRL_IRQ_EN_POS);
}

void neurona_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    NEURONA_REG(base, NEURONA_CTRL_OFS) = NEURONA_PON(CTRL_IRQ_EN_POS, v);
}

uint32_t neurona_estado_y(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), ESTADO_Y_POS);
}

void neurona_borra_estado_y(uintptr_t base) {
    uint32_t estado = NEURONA_REG(base, NEURONA_ESTADO_OFS);
    estado &= ~(1 << ESTADO_Y_POS);
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = estado;
}

uint32_t neurona_estado_desb(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), ESTADO_DESB_POS);
}

void neurona_borra_estado_desb(uintptr_t base) {
    uint32_t estado = NEURONA_REG(base, NEURONA_ESTADO_OFS);
    estado &= ~(1 << ESTADO_DESB_POS);
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = estado;
}

uint32_t neurona_ocupacion_valor(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_OCUPACION_OFS), OCUPACION_VALOR_POS);
}

int neurona_programa(uintptr_t base, double M) {
    if (neurona_comprueba(base) != 0) {
        // Error: no es una neurona
        return -1;
    }

    int exp;
    double mant = frexp(M, &exp);
    uint32_t m0 = (uint32_t)(mant * (1 << 16));
    if (m0 >= (1 << 15) || m0 < (1 << 8)) {
        // Error: M fuera de rango
        return -1;
    }

    neurona_pon_m0_valor(base, m0);
    uint32_t desp = exp + 15;
    neurona_pon_desp_valor(base, desp);

    return 0;
}

int main() {
    uintptr_t base = (uintptr_t)0x10000000; // Simula la dirección del periférico
    double M = 123.456;

    int resultado = neurona_programa(base, M);
    if (resultado != 0) {
        printf("Error: %d\n", resultado);
        return 1;
    }

    printf("Neurona programada con éxito\n");

    return 0;
}
