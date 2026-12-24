/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 21a-pwm-axil: PWM de 4 canales. Igual en cualquier procesador: solo cambia la base. */
#ifndef PWM_H
#define PWM_H
#include <stdint.h>

#define PWM_TAMANO 0x40u
#define PWM_ID 0x21A00100u

/* ID: Identificador: 21A, versión 1.0 */
#define PWM_ID_OFS 0x00u
#define PWM_ID_RESET 0x21A00100u

/* CTRL: Control */
#define PWM_CTRL_OFS 0x04u
#define PWM_CTRL_EN_POS 0u
#define PWM_CTRL_EN_MSK 0x00000001u
#define PWM_CTRL_IRQ_EN_POS 1u
#define PWM_CTRL_IRQ_EN_MSK 0x00000002u
#define PWM_CTRL_PRESC_POS 8u
#define PWM_CTRL_PRESC_MSK 0x0000FF00u

/* ESTADO: Estado */
#define PWM_ESTADO_OFS 0x08u
#define PWM_ESTADO_FIN_POS 0u
#define PWM_ESTADO_FIN_MSK 0x00000001u

/* PERIODO: Periodo */
#define PWM_PERIODO_OFS 0x0Cu
#define PWM_PERIODO_RESET 0x0000FFFFu
#define PWM_PERIODO_VALOR_POS 0u
#define PWM_PERIODO_VALOR_MSK 0x0000FFFFu

/* CUENTA: Cuenta actual */
#define PWM_CUENTA_OFS 0x10u
#define PWM_CUENTA_VALOR_POS 0u
#define PWM_CUENTA_VALOR_MSK 0x0000FFFFu

/* CMP0: Comparador del canal 0 */
#define PWM_CMP0_OFS 0x14u
#define PWM_CMP0_VALOR_POS 0u
#define PWM_CMP0_VALOR_MSK 0x0000FFFFu

/* CMP1: Comparador del canal 1 */
#define PWM_CMP1_OFS 0x18u
#define PWM_CMP1_VALOR_POS 0u
#define PWM_CMP1_VALOR_MSK 0x0000FFFFu

/* CMP2: Comparador del canal 2 */
#define PWM_CMP2_OFS 0x1Cu
#define PWM_CMP2_VALOR_POS 0u
#define PWM_CMP2_VALOR_MSK 0x0000FFFFu

/* CMP3: Comparador del canal 3 */
#define PWM_CMP3_OFS 0x20u
#define PWM_CMP3_VALOR_POS 0u
#define PWM_CMP3_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define PWM_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PWM_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PWM_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un pwm de esta versión; -1 si no */
int pwm_comprueba(uintptr_t base);
uint32_t pwm_ctrl_en(uintptr_t base);
void pwm_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t pwm_ctrl_irq_en(uintptr_t base);
void pwm_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t pwm_ctrl_presc(uintptr_t base);
void pwm_pon_ctrl_presc(uintptr_t base, uint32_t v);
uint32_t pwm_estado_fin(uintptr_t base);
void pwm_borra_estado_fin(uintptr_t base);
uint32_t pwm_periodo_valor(uintptr_t base);
void pwm_pon_periodo_valor(uintptr_t base, uint32_t v);
uint32_t pwm_cuenta_valor(uintptr_t base);
uint32_t pwm_cmp0_valor(uintptr_t base);
void pwm_pon_cmp0_valor(uintptr_t base, uint32_t v);
uint32_t pwm_cmp1_valor(uintptr_t base);
void pwm_pon_cmp1_valor(uintptr_t base, uint32_t v);
uint32_t pwm_cmp2_valor(uintptr_t base);
void pwm_pon_cmp2_valor(uintptr_t base, uint32_t v);
uint32_t pwm_cmp3_valor(uintptr_t base);
void pwm_pon_cmp3_valor(uintptr_t base, uint32_t v);

#endif
