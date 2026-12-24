/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 05d-fsm-binaria: Detector de la secuencia 1011 (binario). Igual en cualquier procesador: solo cambia la base. */
#ifndef DETECTOR_BIN_H
#define DETECTOR_BIN_H
#include <stdint.h>

#define DETECTOR_BIN_TAMANO 0x10u
#define DETECTOR_BIN_ID 0x05D00100u

/* ID: Identificador: 05D, versión 1.0 */
#define DETECTOR_BIN_ID_OFS 0x00u
#define DETECTOR_BIN_ID_RESET 0x05D00100u

/* CTRL: Control */
#define DETECTOR_BIN_CTRL_OFS 0x04u
#define DETECTOR_BIN_CTRL_EN_POS 0u
#define DETECTOR_BIN_CTRL_EN_MSK 0x00000001u
#define DETECTOR_BIN_CTRL_IRQ_EN_POS 1u
#define DETECTOR_BIN_CTRL_IRQ_EN_MSK 0x00000002u

/* FORMA: Forma del núcleo */
#define DETECTOR_BIN_FORMA_OFS 0x08u
#define DETECTOR_BIN_FORMA_ONEHOT_POS 0u
#define DETECTOR_BIN_FORMA_ONEHOT_MSK 0x00000001u

/* ESTADO: Estado; VISTO se borra escribiendo 1 */
#define DETECTOR_BIN_ESTADO_OFS 0x0Cu
#define DETECTOR_BIN_ESTADO_VISTO_POS 0u
#define DETECTOR_BIN_ESTADO_VISTO_MSK 0x00000001u

/* acceso: base es la dirección del periférico para el procesador */
#define DETECTOR_BIN_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define DETECTOR_BIN_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define DETECTOR_BIN_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un detector_bin de esta versión; -1 si no */
int detector_bin_comprueba(uintptr_t base);
uint32_t detector_bin_ctrl_en(uintptr_t base);
void detector_bin_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t detector_bin_ctrl_irq_en(uintptr_t base);
void detector_bin_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t detector_bin_forma_onehot(uintptr_t base);
uint32_t detector_bin_estado_visto(uintptr_t base);
void detector_bin_borra_estado_visto(uintptr_t base);

#endif
