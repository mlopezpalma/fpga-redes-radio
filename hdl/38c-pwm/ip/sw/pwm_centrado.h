/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 38c-pwm: PWM centrado con tiempo muerto. Igual en cualquier procesador: solo cambia la base. */
#ifndef PWM_CENTRADO_H
#define PWM_CENTRADO_H
#include <stdint.h>

#define PWM_CENTRADO_TAMANO 0x20u
#define PWM_CENTRADO_ID 0x38C00100u

/* ID: Identificador: 38C, versión 1.0 */
#define PWM_CENTRADO_ID_OFS 0x00u
#define PWM_CENTRADO_ID_RESET 0x38C00100u

/* CTRL: Control */
#define PWM_CENTRADO_CTRL_OFS 0x04u
#define PWM_CENTRADO_CTRL_EN_POS 0u
#define PWM_CENTRADO_CTRL_EN_MSK 0x00000001u
#define PWM_CENTRADO_CTRL_IRQ_EN_POS 1u
#define PWM_CENTRADO_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado */
#define PWM_CENTRADO_ESTADO_OFS 0x08u
#define PWM_CENTRADO_ESTADO_VALLE_POS 0u
#define PWM_CENTRADO_ESTADO_VALLE_MSK 0x00000001u

/* PER: Medio periodo en ciclos (≥ 2) */
#define PWM_CENTRADO_PER_OFS 0x0Cu
#define PWM_CENTRADO_PER_RESET 0x0000000Au
#define PWM_CENTRADO_PER_VALOR_POS 0u
#define PWM_CENTRADO_PER_VALOR_MSK 0x00000FFFu

/* CICLO: Ciclos altos a cada lado del valle */
#define PWM_CENTRADO_CICLO_OFS 0x10u
#define PWM_CENTRADO_CICLO_VALOR_POS 0u
#define PWM_CENTRADO_CICLO_VALOR_MSK 0x00000FFFu

/* TM: Tiempo muerto en ciclos */
#define PWM_CENTRADO_TM_OFS 0x14u
#define PWM_CENTRADO_TM_RESET 0x00000001u
#define PWM_CENTRADO_TM_VALOR_POS 0u
#define PWM_CENTRADO_TM_VALOR_MSK 0x000000FFu

/* acceso: base es la dirección del periférico para el procesador */
#define PWM_CENTRADO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PWM_CENTRADO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PWM_CENTRADO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un pwm_centrado de esta versión; -1 si no */
int pwm_centrado_comprueba(uintptr_t base);
uint32_t pwm_centrado_ctrl_en(uintptr_t base);
void pwm_centrado_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t pwm_centrado_ctrl_irq_en(uintptr_t base);
void pwm_centrado_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t pwm_centrado_estado_valle(uintptr_t base);
void pwm_centrado_borra_estado_valle(uintptr_t base);
uint32_t pwm_centrado_per_valor(uintptr_t base);
void pwm_centrado_pon_per_valor(uintptr_t base, uint32_t v);
uint32_t pwm_centrado_ciclo_valor(uintptr_t base);
void pwm_centrado_pon_ciclo_valor(uintptr_t base, uint32_t v);
uint32_t pwm_centrado_tm_valor(uintptr_t base);
void pwm_centrado_pon_tm_valor(uintptr_t base, uint32_t v);

#endif
