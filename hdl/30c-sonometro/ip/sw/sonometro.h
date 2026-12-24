/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 30c-sonometro: Sonómetro en dBFS. Igual en cualquier procesador: solo cambia la base. */
#ifndef SONOMETRO_H
#define SONOMETRO_H
#include <stdint.h>

#define SONOMETRO_TAMANO 0x20u
#define SONOMETRO_ID 0x30C00100u

/* ID: Identificador: 30C, versión 1.0 */
#define SONOMETRO_ID_OFS 0x00u
#define SONOMETRO_ID_RESET 0x30C00100u

/* CTRL: Control */
#define SONOMETRO_CTRL_OFS 0x04u
#define SONOMETRO_CTRL_IRQ_EN_POS 0u
#define SONOMETRO_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define SONOMETRO_ESTADO_OFS 0x08u
#define SONOMETRO_ESTADO_NUEVO_POS 0u
#define SONOMETRO_ESTADO_NUEVO_MSK 0x00000001u
#define SONOMETRO_ESTADO_DESB_POS 1u
#define SONOMETRO_ESTADO_DESB_MSK 0x00000002u

/* NIVEL: Último nivel, 1/16 dB con signo (0 = fondo de escala) */
#define SONOMETRO_NIVEL_OFS 0x0Cu
#define SONOMETRO_NIVEL_VALOR_POS 0u
#define SONOMETRO_NIVEL_VALOR_MSK 0x0000FFFFu

/* VENTANA: Muestras por ventana (2^K) */
#define SONOMETRO_VENTANA_OFS 0x10u
#define SONOMETRO_VENTANA_RESET 0x00001000u

/* acceso: base es la dirección del periférico para el procesador */
#define SONOMETRO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SONOMETRO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SONOMETRO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un sonometro de esta versión; -1 si no */
int sonometro_comprueba(uintptr_t base);
uint32_t sonometro_ctrl_irq_en(uintptr_t base);
void sonometro_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t sonometro_estado_nuevo(uintptr_t base);
void sonometro_borra_estado_nuevo(uintptr_t base);
uint32_t sonometro_estado_desb(uintptr_t base);
void sonometro_borra_estado_desb(uintptr_t base);
uint32_t sonometro_nivel_valor(uintptr_t base);
uint32_t sonometro_ventana_valor(uintptr_t base);

#endif
