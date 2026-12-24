/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 59a-espectrograma: Espectrograma mel logarítmico. Igual en cualquier procesador: solo cambia la base. */
#ifndef ESPECTROGRAMA_H
#define ESPECTROGRAMA_H
#include <stdint.h>

#define ESPECTROGRAMA_TAMANO 0x10u
#define ESPECTROGRAMA_ID 0x59A00100u

/* ID: Identificador: 59A, versión 1.0 */
#define ESPECTROGRAMA_ID_OFS 0x00u
#define ESPECTROGRAMA_ID_RESET 0x59A00100u

/* CTRL: Control */
#define ESPECTROGRAMA_CTRL_OFS 0x04u
#define ESPECTROGRAMA_CTRL_EN_POS 0u
#define ESPECTROGRAMA_CTRL_EN_MSK 0x00000001u
#define ESPECTROGRAMA_CTRL_IRQ_EN_POS 1u
#define ESPECTROGRAMA_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define ESPECTROGRAMA_ESTADO_OFS 0x08u
#define ESPECTROGRAMA_ESTADO_TRAMA_POS 0u
#define ESPECTROGRAMA_ESTADO_TRAMA_MSK 0x00000001u
#define ESPECTROGRAMA_ESTADO_DESB_POS 1u
#define ESPECTROGRAMA_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Bandas en el FIFO de salida */
#define ESPECTROGRAMA_OCUPACION_OFS 0x0Cu
#define ESPECTROGRAMA_OCUPACION_VALOR_POS 0u
#define ESPECTROGRAMA_OCUPACION_VALOR_MSK 0x0000003Fu

/* acceso: base es la dirección del periférico para el procesador */
#define ESPECTROGRAMA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ESPECTROGRAMA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ESPECTROGRAMA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un espectrograma de esta versión; -1 si no */
int espectrograma_comprueba(uintptr_t base);
uint32_t espectrograma_ctrl_en(uintptr_t base);
void espectrograma_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t espectrograma_ctrl_irq_en(uintptr_t base);
void espectrograma_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t espectrograma_estado_trama(uintptr_t base);
void espectrograma_borra_estado_trama(uintptr_t base);
uint32_t espectrograma_estado_desb(uintptr_t base);
void espectrograma_borra_estado_desb(uintptr_t base);
uint32_t espectrograma_ocupacion_valor(uintptr_t base);

#endif
