/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 39b-svpwm: Modulación vectorial SVPWM trifásica. Igual en cualquier procesador: solo cambia la base. */
#ifndef SVPWM_H
#define SVPWM_H
#include <stdint.h>

#define SVPWM_TAMANO 0x10u
#define SVPWM_ID 0x39B00100u

/* ID: Identificador: 39B, versión 1.0 */
#define SVPWM_ID_OFS 0x00u
#define SVPWM_ID_RESET 0x39B00100u

/* CTRL: Control */
#define SVPWM_CTRL_OFS 0x04u
#define SVPWM_CTRL_EN_POS 0u
#define SVPWM_CTRL_EN_MSK 0x00000001u
#define SVPWM_CTRL_IRQ_EN_POS 1u
#define SVPWM_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define SVPWM_ESTADO_OFS 0x08u
#define SVPWM_ESTADO_PICO_POS 0u
#define SVPWM_ESTADO_PICO_MSK 0x00000001u
#define SVPWM_ESTADO_DESB_POS 1u
#define SVPWM_ESTADO_DESB_MSK 0x00000002u
#define SVPWM_ESTADO_OCUPACION_POS 8u
#define SVPWM_ESTADO_OCUPACION_MSK 0x00001F00u

/* acceso: base es la dirección del periférico para el procesador */
#define SVPWM_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SVPWM_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SVPWM_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un svpwm de esta versión; -1 si no */
int svpwm_comprueba(uintptr_t base);
uint32_t svpwm_ctrl_en(uintptr_t base);
void svpwm_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t svpwm_ctrl_irq_en(uintptr_t base);
void svpwm_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t svpwm_estado_pico(uintptr_t base);
void svpwm_borra_estado_pico(uintptr_t base);
uint32_t svpwm_estado_desb(uintptr_t base);
void svpwm_borra_estado_desb(uintptr_t base);
uint32_t svpwm_estado_ocupacion(uintptr_t base);

#endif
