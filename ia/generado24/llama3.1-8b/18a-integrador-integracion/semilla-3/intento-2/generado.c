/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 18a-integrador: Integrador con saturación simétrica. Igual en cualquier procesador: solo cambia la base. */
#ifndef INTEGRADOR_H
#define INTEGRADOR_H
#include <stdint.h>

#define INTEGRADOR_TAMANO 0x10u
#define INTEGRADOR_ID 0x18A00100u

/* ID: Identificador: 18A, versión 1.0 */
#define INTEGRADOR_ID_OFS 0x00u
#define INTEGRADOR_ID_RESET 0x18A00100u

/* CTRL: Control */
#define INTEGRADOR_CTRL_OFS 0x04u
#define INTEGRADOR_CTRL_RESET 0x00000001u
#define INTEGRADOR_CTRL_EN_POS 0u
#define INTEGRADOR_CTRL_EN_MSK (1 << INTEGRADOR_CTRL_EN_POS)
#define INTEGRADOR_CTRL_RESTA_POS 1u
#define INTEGRADOR_CTRL_RESTA_MSK (1 << INTEGRADOR_CTRL_RESTA_POS)
#define INTEGRADOR_CTRL_IRQ_EN_POS 2u
#define INTEGRADOR_CTRL_IRQ_EN_MSK (1 << INTEGRADOR_CTRL_IRQ_EN_POS)

/* ESTADO: Estado */
#define INTEGRADOR_ESTADO_OFS 0x08u
#define INTEGRADOR_ESTADO_SATURO_POS 0u
#define INTEGRADOR_ESTADO_SATURO_MSK (1 << INTEGRADOR_ESTADO_SATURO_POS)
#define INTEGRADOR_ESTADO_SAT_POS 1u
#define INTEGRADOR_ESTADO_SAT_MSK (1 << INTEGRADOR_ESTADO_SAT_POS)

/* ACUM: El acumulador, 20 bits con signo */
#define INTEGRADOR_ACUM_OFS 0x0Cu
#define INTEGRADOR_ACUM_VALOR_POS 0u
#define INTEGRADOR_ACUM_VALOR_MSK ((1 << (INTEGRADOR_ACUM_VALOR_POS + 20)) - 1)

/* acceso: base es la dirección del periférico para el procesador */
#define INTEGRADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define INTEGRADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define INTEGRADOR_PON(c, x) (((uint32_t)(x) << c##_POS) | c##_MSK)

/* 0 si en base hay un integrador de esta versión; -1 si no */
int integrador_comprueba(uintptr_t base);
uint32_t integrador_ctrl_en(uintptr_t base);
void integrador_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t integrador_ctrl_resta(uintptr_t base);
void integrador_pon_ctrl_resta(uintptr_t base, uint32_t v);
uint32_t integrador_ctrl_irq_en(uintptr_t base);
void integrador_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t integrador_estado_sat(uintptr_t base);
uint32_t integrador_estado_saturo(uintptr_t base);
void integrador_borra_estado_saturo(uintptr_t base);
uint32_t integrador_acum_valor(uintptr_t base);

#endif
