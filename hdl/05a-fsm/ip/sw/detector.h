/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 05a-fsm: Detector de la secuencia 1011 (one-hot). Igual en cualquier procesador: solo cambia la base. */
#ifndef DETECTOR_H
#define DETECTOR_H
#include <stdint.h>

#define DETECTOR_TAMANO 0x10u
#define DETECTOR_ID 0x05A00100u

/* ID: Identificador: 05A, versión 1.0 */
#define DETECTOR_ID_OFS 0x00u
#define DETECTOR_ID_RESET 0x05A00100u

/* CTRL: Control */
#define DETECTOR_CTRL_OFS 0x04u
#define DETECTOR_CTRL_EN_POS 0u
#define DETECTOR_CTRL_EN_MSK 0x00000001u
#define DETECTOR_CTRL_IRQ_EN_POS 1u
#define DETECTOR_CTRL_IRQ_EN_MSK 0x00000002u

/* FORMA: Forma del núcleo */
#define DETECTOR_FORMA_OFS 0x08u
#define DETECTOR_FORMA_RESET 0x00000001u
#define DETECTOR_FORMA_ONEHOT_POS 0u
#define DETECTOR_FORMA_ONEHOT_MSK 0x00000001u

/* ESTADO: Estado; VISTO se borra escribiendo 1 */
#define DETECTOR_ESTADO_OFS 0x0Cu
#define DETECTOR_ESTADO_VISTO_POS 0u
#define DETECTOR_ESTADO_VISTO_MSK 0x00000001u

/* acceso: base es la dirección del periférico para el procesador */
#define DETECTOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define DETECTOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define DETECTOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un detector de esta versión; -1 si no */
int detector_comprueba(uintptr_t base);
uint32_t detector_ctrl_en(uintptr_t base);
void detector_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t detector_ctrl_irq_en(uintptr_t base);
void detector_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t detector_forma_onehot(uintptr_t base);
uint32_t detector_estado_visto(uintptr_t base);
void detector_borra_estado_visto(uintptr_t base);

#endif
