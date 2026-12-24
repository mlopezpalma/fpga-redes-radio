/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 60b-radio-cognitiva: Radio cognitiva. Igual en cualquier procesador: solo cambia la base. */
#ifndef RADIO_COGNITIVA_H
#define RADIO_COGNITIVA_H
#include <stdint.h>

#define RADIO_COGNITIVA_TAMANO 0x10u
#define RADIO_COGNITIVA_ID 0x60B00100u

/* ID: Identificador: 60B, versión 1.0 */
#define RADIO_COGNITIVA_ID_OFS 0x00u
#define RADIO_COGNITIVA_ID_RESET 0x60B00100u

/* CTRL: Control */
#define RADIO_COGNITIVA_CTRL_OFS 0x04u
#define RADIO_COGNITIVA_CTRL_BARRE_POS 0u
#define RADIO_COGNITIVA_CTRL_BARRE_MSK 0x00000001u
#define RADIO_COGNITIVA_CTRL_IRQ_EN_POS 1u
#define RADIO_COGNITIVA_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define RADIO_COGNITIVA_ESTADO_OFS 0x08u
#define RADIO_COGNITIVA_ESTADO_FIN_POS 0u
#define RADIO_COGNITIVA_ESTADO_FIN_MSK 0x00000001u
#define RADIO_COGNITIVA_ESTADO_DESB_OCU_POS 1u
#define RADIO_COGNITIVA_ESTADO_DESB_OCU_MSK 0x00000002u
#define RADIO_COGNITIVA_ESTADO_DESB_CLS_POS 2u
#define RADIO_COGNITIVA_ESTADO_DESB_CLS_MSK 0x00000004u

/* acceso: base es la dirección del periférico para el procesador */
#define RADIO_COGNITIVA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define RADIO_COGNITIVA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define RADIO_COGNITIVA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un radio_cognitiva de esta versión; -1 si no */
int radio_cognitiva_comprueba(uintptr_t base);
void radio_cognitiva_dispara_ctrl_barre(uintptr_t base);
uint32_t radio_cognitiva_ctrl_irq_en(uintptr_t base);
void radio_cognitiva_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t radio_cognitiva_estado_fin(uintptr_t base);
void radio_cognitiva_borra_estado_fin(uintptr_t base);
uint32_t radio_cognitiva_estado_desb_ocu(uintptr_t base);
void radio_cognitiva_borra_estado_desb_ocu(uintptr_t base);
uint32_t radio_cognitiva_estado_desb_cls(uintptr_t base);
void radio_cognitiva_borra_estado_desb_cls(uintptr_t base);

#endif
