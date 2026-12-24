/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 22a-registrador-adc: Registrador de un ADC SPI. Igual en cualquier procesador: solo cambia la base. */
#ifndef REGISTRADOR_H
#define REGISTRADOR_H
#include <stdint.h>

#define REGISTRADOR_TAMANO 0x20u
#define REGISTRADOR_ID 0x22A00100u

/* ID: Identificador: 22A, versión 1.0 */
#define REGISTRADOR_ID_OFS 0x00u
#define REGISTRADOR_ID_RESET 0x22A00100u

/* CTRL: Control */
#define REGISTRADOR_CTRL_OFS 0x04u
#define REGISTRADOR_CTRL_EN_POS 0u
#define REGISTRADOR_CTRL_EN_MSK 0x00000001u
#define REGISTRADOR_CTRL_PATRON_POS 1u
#define REGISTRADOR_CTRL_PATRON_MSK 0x00000002u
#define REGISTRADOR_CTRL_IRQ_EN_POS 2u
#define REGISTRADOR_CTRL_IRQ_EN_MSK 0x00000004u

/* DIVISOR: SCLK = f/(2·DIVISOR) */
#define REGISTRADOR_DIVISOR_OFS 0x08u
#define REGISTRADOR_DIVISOR_RESET 0x00000004u
#define REGISTRADOR_DIVISOR_VALOR_POS 0u
#define REGISTRADOR_DIVISOR_VALOR_MSK 0x000000FFu

/* PERIODO: Ciclos entre conversiones */
#define REGISTRADOR_PERIODO_OFS 0x0Cu
#define REGISTRADOR_PERIODO_RESET 0x000003E8u
#define REGISTRADOR_PERIODO_VALOR_POS 0u
#define REGISTRADOR_PERIODO_VALOR_MSK 0x00FFFFFFu

/* LONGITUD: Muestras por trama (TLAST) */
#define REGISTRADOR_LONGITUD_OFS 0x10u
#define REGISTRADOR_LONGITUD_RESET 0x00000100u
#define REGISTRADOR_LONGITUD_VALOR_POS 0u
#define REGISTRADOR_LONGITUD_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado */
#define REGISTRADOR_ESTADO_OFS 0x14u
#define REGISTRADOR_ESTADO_PERDIDA_POS 0u
#define REGISTRADOR_ESTADO_PERDIDA_MSK 0x00000001u

/* MUESTRAS: Muestras enviadas */
#define REGISTRADOR_MUESTRAS_OFS 0x18u

/* PERDIDAS: Muestras perdidas */
#define REGISTRADOR_PERDIDAS_OFS 0x1Cu

/* acceso: base es la dirección del periférico para el procesador */
#define REGISTRADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define REGISTRADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define REGISTRADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un registrador de esta versión; -1 si no */
int registrador_comprueba(uintptr_t base);
uint32_t registrador_ctrl_en(uintptr_t base);
void registrador_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t registrador_ctrl_patron(uintptr_t base);
void registrador_pon_ctrl_patron(uintptr_t base, uint32_t v);
uint32_t registrador_ctrl_irq_en(uintptr_t base);
void registrador_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t registrador_divisor_valor(uintptr_t base);
void registrador_pon_divisor_valor(uintptr_t base, uint32_t v);
uint32_t registrador_periodo_valor(uintptr_t base);
void registrador_pon_periodo_valor(uintptr_t base, uint32_t v);
uint32_t registrador_longitud_valor(uintptr_t base);
void registrador_pon_longitud_valor(uintptr_t base, uint32_t v);
uint32_t registrador_estado_perdida(uintptr_t base);
void registrador_borra_estado_perdida(uintptr_t base);
uint32_t registrador_muestras_valor(uintptr_t base);
uint32_t registrador_perdidas_valor(uintptr_t base);

#endif
