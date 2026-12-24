/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 30a-i2s: Maestro I2S estéreo. Igual en cualquier procesador: solo cambia la base. */
#ifndef I2S_H
#define I2S_H
#include <stdint.h>

#define I2S_TAMANO 0x10u
#define I2S_ID 0x30A00100u

/* ID: Identificador: 30A, versión 1.0 */
#define I2S_ID_OFS 0x00u
#define I2S_ID_RESET 0x30A00100u

/* CTRL: Control */
#define I2S_CTRL_OFS 0x04u
#define I2S_CTRL_EN_POS 0u
#define I2S_CTRL_EN_MSK 0x00000001u
#define I2S_CTRL_IRQ_EN_POS 1u
#define I2S_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define I2S_ESTADO_OFS 0x08u
#define I2S_ESTADO_SUBD_POS 0u
#define I2S_ESTADO_SUBD_MSK 0x00000001u
#define I2S_ESTADO_DESB_POS 1u
#define I2S_ESTADO_DESB_MSK 0x00000002u
#define I2S_ESTADO_OCUP_TX_POS 8u
#define I2S_ESTADO_OCUP_TX_MSK 0x00000700u

/* acceso: base es la dirección del periférico para el procesador */
#define I2S_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define I2S_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define I2S_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un i2s de esta versión; -1 si no */
int i2s_comprueba(uintptr_t base);
uint32_t i2s_ctrl_en(uintptr_t base);
void i2s_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t i2s_ctrl_irq_en(uintptr_t base);
void i2s_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t i2s_estado_subd(uintptr_t base);
void i2s_borra_estado_subd(uintptr_t base);
uint32_t i2s_estado_desb(uintptr_t base);
void i2s_borra_estado_desb(uintptr_t base);
uint32_t i2s_estado_ocup_tx(uintptr_t base);

#endif
