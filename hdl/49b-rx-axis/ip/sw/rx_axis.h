/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 49b-rx-axis: Ruta de recepción del AD9361 al DMA. Igual en cualquier procesador: solo cambia la base. */
#ifndef RX_AXIS_H
#define RX_AXIS_H
#include <stdint.h>

#define RX_AXIS_TAMANO 0x20u
#define RX_AXIS_ID 0x49B00100u

/* ID: Identificador: 49B, versión 1.0 */
#define RX_AXIS_ID_OFS 0x00u
#define RX_AXIS_ID_RESET 0x49B00100u

/* FORMA: Muestras por paquete (PAQ) */
#define RX_AXIS_FORMA_OFS 0x04u
#define RX_AXIS_FORMA_RESET 0x00000100u
#define RX_AXIS_FORMA_VALOR_POS 0u
#define RX_AXIS_FORMA_VALOR_MSK 0x0000FFFFu

/* CTRL: Control */
#define RX_AXIS_CTRL_OFS 0x08u
#define RX_AXIS_CTRL_MODO2R_POS 0u
#define RX_AXIS_CTRL_MODO2R_MSK 0x00000001u

/* ESTADO: Estado */
#define RX_AXIS_ESTADO_OFS 0x0Cu
#define RX_AXIS_ESTADO_ENG_POS 0u
#define RX_AXIS_ESTADO_ENG_MSK 0x00000001u

/* DESBORDE: Muestras perdidas porque el DMA no estaba listo */
#define RX_AXIS_DESBORDE_OFS 0x10u
#define RX_AXIS_DESBORDE_VALOR_POS 0u
#define RX_AXIS_DESBORDE_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define RX_AXIS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define RX_AXIS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define RX_AXIS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un rx_axis de esta versión; -1 si no */
int rx_axis_comprueba(uintptr_t base);
uint32_t rx_axis_forma_valor(uintptr_t base);
uint32_t rx_axis_ctrl_modo2r(uintptr_t base);
void rx_axis_pon_ctrl_modo2r(uintptr_t base, uint32_t v);
uint32_t rx_axis_estado_eng(uintptr_t base);
uint32_t rx_axis_desborde_valor(uintptr_t base);

#endif
