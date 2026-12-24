/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 58a-mac-doble: Dos productos escalares INT8 con un multiplicador. Igual en cualquier procesador: solo cambia la base. */
#ifndef MAC_DOBLE_H
#define MAC_DOBLE_H
#include <stdint.h>

#define MAC_DOBLE_TAMANO 0x10u
#define MAC_DOBLE_ID 0x58A00100u

/* ID: Identificador: 58A, versión 1.0 */
#define MAC_DOBLE_ID_OFS 0x00u
#define MAC_DOBLE_ID_RESET 0x58A00100u

/* CTRL: Control */
#define MAC_DOBLE_CTRL_OFS 0x04u
#define MAC_DOBLE_CTRL_DESP_POS 0u
#define MAC_DOBLE_CTRL_DESP_MSK 0x0000001Fu
#define MAC_DOBLE_CTRL_RELU_POS 5u
#define MAC_DOBLE_CTRL_RELU_MSK 0x00000020u
#define MAC_DOBLE_CTRL_IRQ_EN_POS 6u
#define MAC_DOBLE_CTRL_IRQ_EN_MSK 0x00000040u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define MAC_DOBLE_ESTADO_OFS 0x08u
#define MAC_DOBLE_ESTADO_Y_POS 0u
#define MAC_DOBLE_ESTADO_Y_MSK 0x00000001u
#define MAC_DOBLE_ESTADO_DESB_POS 1u
#define MAC_DOBLE_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Salidas en el FIFO */
#define MAC_DOBLE_OCUPACION_OFS 0x0Cu
#define MAC_DOBLE_OCUPACION_VALOR_POS 0u
#define MAC_DOBLE_OCUPACION_VALOR_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define MAC_DOBLE_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MAC_DOBLE_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MAC_DOBLE_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mac_doble de esta versión; -1 si no */
int mac_doble_comprueba(uintptr_t base);
uint32_t mac_doble_ctrl_desp(uintptr_t base);
void mac_doble_pon_ctrl_desp(uintptr_t base, uint32_t v);
uint32_t mac_doble_ctrl_relu(uintptr_t base);
void mac_doble_pon_ctrl_relu(uintptr_t base, uint32_t v);
uint32_t mac_doble_ctrl_irq_en(uintptr_t base);
void mac_doble_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t mac_doble_estado_y(uintptr_t base);
void mac_doble_borra_estado_y(uintptr_t base);
uint32_t mac_doble_estado_desb(uintptr_t base);
void mac_doble_borra_estado_desb(uintptr_t base);
uint32_t mac_doble_ocupacion_valor(uintptr_t base);

#endif
