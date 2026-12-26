#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include "ip/sw/neurona.h"
#include <stdint.h>

#ifndef NEURONA_H
#define NEURONA_H

/* ID: Identificador: 51A, versión 1.0 */
#define NEURONA_ID_OFS 0x00u
#define NEURONA_ID_RESET 0x51A00100u

/* M0: Multiplicador de requantización: M = m0 · 2^-desp */
#define NEURONA_M0_OFS 0x04u
#define NEURONA_M0_RESET 0x00008000u
#define NEURONA_M0_VALOR_POS 0u
#define NEURONA_M0_VALOR_MSK 0x0000FFFFu

/* DESP: Desplazamiento de requantización (1 a 63) */
#define NEURONA_DESP_OFS 0x08u
#define NEURONA_DESP_RESET 0x00000010u
#define NEURONA_DESP_VALOR_POS 0u
#define NEURONA_DESP_VALOR_MSK 0x0000003Fu

/* CTRL: Control */
#define NEURONA_CTRL_OFS 0x0Cu
#define NEURONA_CTRL_IRQ_EN_POS 0u
#define NEURONA_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define NEURONA_ESTADO_OFS 0x10u
#define NEURONA_ESTADO_Y_POS 0u
#define NEURONA_ESTADO_Y_MSK 0x00000001u
#define NEURONA_ESTADO_DESB_POS 1u
#define NEURONA_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Salidas en el FIFO */
#define NEURONA_OCUPACION_OFS 0x14u
#define NEURONA_OCUPACION_VALOR_POS 0u
#define NEURONA_OCUPACION_VALOR_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define NEURONA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define NEURONA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define NEURONA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un neurona de esta versión; -1 si no */
int neurona_comprueba(uintptr_t base);
uint32_t neurona_m0_valor(uintptr_t base);
void neurona_pon_m0_valor(uintptr_t base, uint32_t v);
uint32_t neurona_desp_valor(uintptr_t base);
void neurona_pon_desp_valor(uintptr_t base, uint32_t v);
uint32_t neurona_ctrl_irq_en(uintptr_t base);
void neurona_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t neurona_estado_y(uintptr_t base);
void neurona_borra_estado_y(uintptr_t base);
uint32_t neurona_estado_desb(uintptr_t base);
void neurona_borra_estado_desb(uintptr_t base);
uint32_t neurona_ocupacion_valor(uintptr_t base);

#endif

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
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_CTRL_OFS), NEURONA_CTRL_IRQ_EN_POS);
}

void neurona_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    NEURONA_REG(base, NEURONA_CTRL_OFS) = NEURONA_PON(NEURONA_CTRL_IRQ_EN_POS, v);
}

uint32_t neurona_estado_y(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), NEURONA_ESTADO_Y_POS);
}

void neurona_borra_estado_y(uintptr_t base) {
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = 0;
}

uint32_t neurona_estado_desb(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_ESTADO_OFS), NEURONA_ESTADO_DESB_POS);
}

void neurona_borra_estado_desb(uintptr_t base) {
    NEURONA_REG(base, NEURONA_ESTADO_OFS) = 0;
}

uint32_t neurona_ocupacion_valor(uintptr_t base) {
    return NEURONA_CAMPO(NEURONA_REG(base, NEURONA_OCUPACION_OFS), NEURONA_OCUPACION_VALOR_POS);
}

int neurona_programa(uintptr_t base, double M) {
    if (neurona_comprueba(base) != 0)
        return -1;

    int exp;
    double frac = frexp(M, &exp);

    uint32_t m0 = (uint32_t)(frac * pow(2.0, 16.0));
    uint32_t desp;
    if (m0 >= pow(2.0, 15.0)) {
        desp = -1; /* error */
    } else {
        desp = exp + 63;
        if (desp < 1 || desp > 63) {
            return -1; /* error */
        }
    }

    neurona_pon_m0_valor(base, m0);
    neurona_pon_desp_valor(base, desp);

    return 0;
}

int main() {
    uint32_t neurona[] = {
        0x51A00100, /* ID */
        0x00008000, /* M0 */
        0x00000010, /* DESP */
        0x00000001, /* CTRL (IRQ_EN) */
        0x00000001, /* ESTADO (Y) */
        0x00000002, /* ESTADO (DESB) */
        0x00000000, /* OCUPACION (VALOR) */
    };

    uintptr_t base = (uintptr_t)&neurona;
    double M = 123.456;

    int resultado = neurona_programa(base, M);
    if (resultado == -1)
        printf("Error: %d\n", resultado);
    else
        printf("Programación exitosa!\n");

    return 0;
}
