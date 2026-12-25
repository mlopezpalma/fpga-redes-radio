#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>

#include "ip/sw/neurona.h"

int neurona_comprueba(uintptr_t base) {
    uint32_t id = NEURONA_REG(base, NEURONA_ID_OFS);
    return (id == NEURONA_ID_RESET) ? 0 : -1;
}

uint32_t neurona_m0_valor(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_M0_OFS), NEURONA_M0_VALOR_POS);
}

void neurona_pon_m0_valor(uintptr_t base, uint32_t v) {
    NEURONA_REG(base, NEURONA_M0_OFS) = NEURONA_PON(NEURONA_M0_VALOR_POS, v);
}

uint32_t neurona_desp_valor(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_DESP_OFS), NEURONA_DESP_VALOR_POS);
}

void neurona_pon_desp_valor(uintptr_t base, uint32_t v) {
    NEURONA_REG(base, NEURONA_DESP_OFS) = NEURONA_PON(NEURONA_DESP_VALOR_POS, v);
}

uint32_t neurona_ctrl_irq_en(uintptr_t base) {
    return (NEURONA_REG(base, NEURONA_CTRL_OFS) & NEURONA_CTRL_IRQ_EN_MSK) >> NEURONA_CTRL_IRQ_EN_POS;
}

void neurona_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    NEURONA_REG(base, NEURONA_CTRL_OFS) = (NEURONA_REG(base, NEURONA_CTRL_OFS) & ~NEURONA_CTRL_IRQ_EN_MSK)
                                            | ((v << NEURONA_CTRL_IRQ_EN_POS) & NEURONA_CTRL_IRQ_EN_MSK);
}

uint32_t neurona_estado_y(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), NEURONA_ESTADO_Y_POS);
}

void neurona_borra_estado_y(uintptr_t base) {
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = (NEURONA_REG(base, NEURONA_ESTADO_OFS) & ~NEURONA_ESTADO_Y_MSK)
                                            | ((1 << NEURONA_ESTADO_Y_POS) & NEURONA_ESTADO_Y_MSK);
}

uint32_t neurona_estado_desb(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), NEURONA_ESTADO_DESB_POS);
}

void neurona_borra_estado_desb(uintptr_t base) {
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = (NEURONA_REG(base, NEURONA_ESTADO_OFS) & ~NEURONA_ESTADO_DESB_MSK)
                                            | ((1 << NEURONA_ESTADO_DESB_POS) & NEURONA_ESTADO_DESB_MSK);
}

uint32_t neurona_ocupacion_valor(uintptr_t base) {
    return (NEURONA_REG(base, NEURONA_OCUPACION_OFS) & NEURONA_OCUPACION_VALOR_MSK) >> NEURONA_OCUPACION_VALOR_POS;
}

int neurona_programa(uintptr_t base, double M) {
    if (neurona_comprueba(base) == -1) return -1;

    double m0, desp;
    int exp;
    frexp(M, &exp);
    m0 = pow(2.0, 15.0 + exp);
    if (m0 >= pow(2.0, 16.0)) {
        printf("Error: M ≥ 2^15\n");
        return -1;
    }
    desp = 64.0 - exp;

    neurona_pon_m0_valor(base, (uint32_t)m0);
    neurona_pon_desp_valor(base, (uint32_t)desp);

    return 0;
}

int main() {
    uint8_t neurona_map[] = {0x51A00100, 0x00008000, 0x00000010};
    uintptr_t base_neurona = (uintptr_t)&neurona_map;

    printf("Comprobando la neurona...\n");
    int resultado = neurona_comprueba(base_neurona);
    if (resultado == -1) {
        printf("No se encontró una neurona con el ID 51A00100\n");
        return EXIT_FAILURE;
    }

    double M = 3.14159265358979323846; // Un ejemplo de valor para M
    resultado = neurona_programa(base_neurona, M);
    if (resultado == -1) {
        printf("Error al programar la neurona\n");
        return EXIT_FAILURE;
    }

    printf("La neurona está configurada con M0 = %u y DESP = %u\n", neurona_m0_valor(base_neurona),
           neurona_desp_valor(base_neurona));

    return EXIT_SUCCESS;
}
