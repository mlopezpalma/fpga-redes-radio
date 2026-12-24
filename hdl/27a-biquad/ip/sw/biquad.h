/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 27a-biquad: Biquad de segundo orden. Igual en cualquier procesador: solo cambia la base. */
#ifndef BIQUAD_H
#define BIQUAD_H
#include <stdint.h>

#define BIQUAD_TAMANO 0x20u
#define BIQUAD_ID 0x27A00100u

/* ID: Identificador: 27A, versión 1.0 */
#define BIQUAD_ID_OFS 0x00u
#define BIQUAD_ID_RESET 0x27A00100u

/* CTRL: Control */
#define BIQUAD_CTRL_OFS 0x04u
#define BIQUAD_CTRL_RESET 0x00000004u
#define BIQUAD_CTRL_MODO_POS 0u
#define BIQUAD_CTRL_MODO_MSK 0x00000001u
#define BIQUAD_CTRL_RE_POS 1u
#define BIQUAD_CTRL_RE_MSK 0x00000002u
#define BIQUAD_CTRL_SAT_POS 2u
#define BIQUAD_CTRL_SAT_MSK 0x00000004u
#define BIQUAD_CTRL_IRQ_EN_POS 3u
#define BIQUAD_CTRL_IRQ_EN_MSK 0x00000008u

/* ESTADO: Estado; escribir 1 borra */
#define BIQUAD_ESTADO_OFS 0x08u
#define BIQUAD_ESTADO_DESB_POS 0u
#define BIQUAD_ESTADO_DESB_MSK 0x00000001u

/* B0: b0, Q2.16 (reset: 1,0, el filtro deja pasar) */
#define BIQUAD_B0_OFS 0x0Cu
#define BIQUAD_B0_RESET 0x00010000u
#define BIQUAD_B0_VALOR_POS 0u
#define BIQUAD_B0_VALOR_MSK 0x0003FFFFu

/* B1: b1, Q2.16 */
#define BIQUAD_B1_OFS 0x10u
#define BIQUAD_B1_VALOR_POS 0u
#define BIQUAD_B1_VALOR_MSK 0x0003FFFFu

/* B2: b2, Q2.16 */
#define BIQUAD_B2_OFS 0x14u
#define BIQUAD_B2_VALOR_POS 0u
#define BIQUAD_B2_VALOR_MSK 0x0003FFFFu

/* A1: a1, Q2.16 (se resta) */
#define BIQUAD_A1_OFS 0x18u
#define BIQUAD_A1_VALOR_POS 0u
#define BIQUAD_A1_VALOR_MSK 0x0003FFFFu

/* A2: a2, Q2.16 (se resta) */
#define BIQUAD_A2_OFS 0x1Cu
#define BIQUAD_A2_VALOR_POS 0u
#define BIQUAD_A2_VALOR_MSK 0x0003FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define BIQUAD_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define BIQUAD_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define BIQUAD_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un biquad de esta versión; -1 si no */
int biquad_comprueba(uintptr_t base);
uint32_t biquad_ctrl_modo(uintptr_t base);
void biquad_pon_ctrl_modo(uintptr_t base, uint32_t v);
uint32_t biquad_ctrl_re(uintptr_t base);
void biquad_pon_ctrl_re(uintptr_t base, uint32_t v);
uint32_t biquad_ctrl_sat(uintptr_t base);
void biquad_pon_ctrl_sat(uintptr_t base, uint32_t v);
uint32_t biquad_ctrl_irq_en(uintptr_t base);
void biquad_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t biquad_estado_desb(uintptr_t base);
void biquad_borra_estado_desb(uintptr_t base);
uint32_t biquad_b0_valor(uintptr_t base);
void biquad_pon_b0_valor(uintptr_t base, uint32_t v);
uint32_t biquad_b1_valor(uintptr_t base);
void biquad_pon_b1_valor(uintptr_t base, uint32_t v);
uint32_t biquad_b2_valor(uintptr_t base);
void biquad_pon_b2_valor(uintptr_t base, uint32_t v);
uint32_t biquad_a1_valor(uintptr_t base);
void biquad_pon_a1_valor(uintptr_t base, uint32_t v);
uint32_t biquad_a2_valor(uintptr_t base);
void biquad_pon_a2_valor(uintptr_t base, uint32_t v);

#endif
