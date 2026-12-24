/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 59d-anomalias: Detector de anomalías de un robot. Igual en cualquier procesador: solo cambia la base. */
#ifndef ANOMALIAS_H
#define ANOMALIAS_H
#include <stdint.h>

#define ANOMALIAS_TAMANO 0x10u
#define ANOMALIAS_ID 0x59D00100u

/* ID: Identificador: 59D, versión 1.0 */
#define ANOMALIAS_ID_OFS 0x00u
#define ANOMALIAS_ID_RESET 0x59D00100u

/* CTRL: Control */
#define ANOMALIAS_CTRL_OFS 0x04u
#define ANOMALIAS_CTRL_IRQ_EN_POS 0u
#define ANOMALIAS_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define ANOMALIAS_ESTADO_OFS 0x08u
#define ANOMALIAS_ESTADO_TRAMA_POS 0u
#define ANOMALIAS_ESTADO_TRAMA_MSK 0x00000001u
#define ANOMALIAS_ESTADO_DESB_RES_POS 1u
#define ANOMALIAS_ESTADO_DESB_RES_MSK 0x00000002u
#define ANOMALIAS_ESTADO_DESB_CLS_POS 2u
#define ANOMALIAS_ESTADO_DESB_CLS_MSK 0x00000004u

/* acceso: base es la dirección del periférico para el procesador */
#define ANOMALIAS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ANOMALIAS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ANOMALIAS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un anomalias de esta versión; -1 si no */
int anomalias_comprueba(uintptr_t base);
uint32_t anomalias_ctrl_irq_en(uintptr_t base);
void anomalias_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t anomalias_estado_trama(uintptr_t base);
void anomalias_borra_estado_trama(uintptr_t base);
uint32_t anomalias_estado_desb_res(uintptr_t base);
void anomalias_borra_estado_desb_res(uintptr_t base);
uint32_t anomalias_estado_desb_cls(uintptr_t base);
void anomalias_borra_estado_desb_cls(uintptr_t base);

#endif
