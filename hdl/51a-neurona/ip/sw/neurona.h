/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 51a-neurona: Neurona cuantizada de 8 bits. Igual en cualquier procesador: solo cambia la base. */
#ifndef NEURONA_H
#define NEURONA_H
#include <stdint.h>

#define NEURONA_TAMANO 0x20u
#define NEURONA_ID 0x51A00100u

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
