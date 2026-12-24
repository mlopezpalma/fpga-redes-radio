/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 49a-lvds-iq: Desentramado LVDS del AD9361. Igual en cualquier procesador: solo cambia la base. */
#ifndef LVDS_IQ_H
#define LVDS_IQ_H
#include <stdint.h>

#define LVDS_IQ_TAMANO 0x10u
#define LVDS_IQ_ID 0x49A00100u

/* ID: Identificador: 49A, versión 1.0 */
#define LVDS_IQ_ID_OFS 0x00u
#define LVDS_IQ_ID_RESET 0x49A00100u

/* CTRL: Control */
#define LVDS_IQ_CTRL_OFS 0x04u
#define LVDS_IQ_CTRL_MODO2R_POS 0u
#define LVDS_IQ_CTRL_MODO2R_MSK 0x00000001u
#define LVDS_IQ_CTRL_IRQ_EN_POS 1u
#define LVDS_IQ_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define LVDS_IQ_ESTADO_OFS 0x08u
#define LVDS_IQ_ESTADO_ENG_POS 0u
#define LVDS_IQ_ESTADO_ENG_MSK 0x00000001u
#define LVDS_IQ_ESTADO_ERR_POS 1u
#define LVDS_IQ_ESTADO_ERR_MSK 0x00000002u
#define LVDS_IQ_ESTADO_DESB_POS 2u
#define LVDS_IQ_ESTADO_DESB_MSK 0x00000004u

/* OCUPACION: Muestras en el FIFO de salida */
#define LVDS_IQ_OCUPACION_OFS 0x0Cu
#define LVDS_IQ_OCUPACION_VALOR_POS 0u
#define LVDS_IQ_OCUPACION_VALOR_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define LVDS_IQ_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define LVDS_IQ_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define LVDS_IQ_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un lvds_iq de esta versión; -1 si no */
int lvds_iq_comprueba(uintptr_t base);
uint32_t lvds_iq_ctrl_modo2r(uintptr_t base);
void lvds_iq_pon_ctrl_modo2r(uintptr_t base, uint32_t v);
uint32_t lvds_iq_ctrl_irq_en(uintptr_t base);
void lvds_iq_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t lvds_iq_estado_eng(uintptr_t base);
uint32_t lvds_iq_estado_err(uintptr_t base);
void lvds_iq_borra_estado_err(uintptr_t base);
uint32_t lvds_iq_estado_desb(uintptr_t base);
void lvds_iq_borra_estado_desb(uintptr_t base);
uint32_t lvds_iq_ocupacion_valor(uintptr_t base);

#endif
