/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 19b-soc-picorv32: SoC PicoRV32 con acelerador. Igual en cualquier procesador: solo cambia la base. */
#ifndef SOC_H
#define SOC_H
#include <stdint.h>

#define SOC_TAMANO 0x10u
#define SOC_ID 0x19B00100u

/* ID: Identificador: 19B, versión 1.0 */
#define SOC_ID_OFS 0x00u
#define SOC_ID_RESET 0x19B00100u

/* CTRL: Control */
#define SOC_CTRL_OFS 0x04u
#define SOC_CTRL_EN_POS 0u
#define SOC_CTRL_EN_MSK 0x00000001u
#define SOC_CTRL_IRQ_EN_POS 1u
#define SOC_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define SOC_ESTADO_OFS 0x08u
#define SOC_ESTADO_DATO_POS 0u
#define SOC_ESTADO_DATO_MSK 0x00000001u
#define SOC_ESTADO_TRAP_POS 1u
#define SOC_ESTADO_TRAP_MSK 0x00000002u
#define SOC_ESTADO_DESB_POS 2u
#define SOC_ESTADO_DESB_MSK 0x00000004u
#define SOC_ESTADO_OCUPACION_POS 8u
#define SOC_ESTADO_OCUPACION_MSK 0x00001F00u

/* acceso: base es la dirección del periférico para el procesador */
#define SOC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SOC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SOC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un soc de esta versión; -1 si no */
int soc_comprueba(uintptr_t base);
uint32_t soc_ctrl_en(uintptr_t base);
void soc_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t soc_ctrl_irq_en(uintptr_t base);
void soc_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t soc_estado_dato(uintptr_t base);
void soc_borra_estado_dato(uintptr_t base);
uint32_t soc_estado_trap(uintptr_t base);
uint32_t soc_estado_desb(uintptr_t base);
void soc_borra_estado_desb(uintptr_t base);
uint32_t soc_estado_ocupacion(uintptr_t base);

#endif
