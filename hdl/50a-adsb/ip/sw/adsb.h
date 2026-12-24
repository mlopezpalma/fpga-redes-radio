/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 50a-adsb: Receptor Mode S / ADS-B. Igual en cualquier procesador: solo cambia la base. */
#ifndef ADSB_H
#define ADSB_H
#include <stdint.h>

#define ADSB_TAMANO 0x20u
#define ADSB_ID 0x50A00100u

/* ID: Identificador: 50A, versión 1.0 */
#define ADSB_ID_OFS 0x00u
#define ADSB_ID_RESET 0x50A00100u

/* UMBRAL: Suma mínima de los cuatro pulsos del preámbulo */
#define ADSB_UMBRAL_OFS 0x04u
#define ADSB_UMBRAL_RESET 0x00000078u
#define ADSB_UMBRAL_VALOR_POS 0u
#define ADSB_UMBRAL_VALOR_MSK 0x00003FFFu

/* CTRL: Control */
#define ADSB_CTRL_OFS 0x08u
#define ADSB_CTRL_IRQ_EN_POS 0u
#define ADSB_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define ADSB_ESTADO_OFS 0x0Cu
#define ADSB_ESTADO_MSG_POS 0u
#define ADSB_ESTADO_MSG_MSK 0x00000001u
#define ADSB_ESTADO_DESB_POS 1u
#define ADSB_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Mensajes en el FIFO de salida */
#define ADSB_OCUPACION_OFS 0x10u
#define ADSB_OCUPACION_VALOR_POS 0u
#define ADSB_OCUPACION_VALOR_MSK 0x0000000Fu

/* acceso: base es la dirección del periférico para el procesador */
#define ADSB_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ADSB_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ADSB_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un adsb de esta versión; -1 si no */
int adsb_comprueba(uintptr_t base);
uint32_t adsb_umbral_valor(uintptr_t base);
void adsb_pon_umbral_valor(uintptr_t base, uint32_t v);
uint32_t adsb_ctrl_irq_en(uintptr_t base);
void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t adsb_estado_msg(uintptr_t base);
void adsb_borra_estado_msg(uintptr_t base);
uint32_t adsb_estado_desb(uintptr_t base);
void adsb_borra_estado_desb(uintptr_t base);
uint32_t adsb_ocupacion_valor(uintptr_t base);

#endif
