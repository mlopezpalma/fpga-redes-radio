#ifndef CAN_H
#define CAN_H
#include <stdint.h>

#define CAN_TAMANO 0x40u
#define CAN_ID 0x23B00100u

/* ID: Identificador: 23B, versión 1.0 */
#define CAN_ID_OFS 0x00u
#define CAN_ID_RESET 0x23B00100u

/* CTRL: Control */
#define CAN_CTRL_OFS 0x04u
#define CAN_CTRL_ENVIA_POS 0u
#define CAN_CTRL_ENVIA_MSK 0x00000001u
#define CAN_CTRL_IRQ_EN_POS 1u
#define CAN_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define CAN_ESTADO_OFS 0x08u
#define CAN_ESTADO_PEND_POS 0u
#define CAN_ESTADO_PEND_MSK 0x00000001u
#define CAN_ESTADO_HECHO_POS 1u
#define CAN_ESTADO_HECHO_MSK 0x00000002u
#define CAN_ESTADO_PERDIDO_POS 2u
#define CAN_ESTADO_PERDIDO_MSK 0x00000004u
#define CAN_ESTADO_RX_POS 3u
#define CAN_ESTADO_RX_MSK 0x00000008u
#define CAN_ESTADO_ERR_POS 4u
#define CAN_ESTADO_ERR_MSK 0x00000010u

/* TX_ID: Identificador de 11 bits */
#define CAN_TX_ID_OFS 0x0Cu
#define CAN_TX_ID_VALOR_POS 0u
#define CAN_TX_ID_VALOR_MSK 0x000007FFu

/* TX_DLC: Bytes de datos (0 a 8) */
#define CAN_TX_DLC_OFS 0x10u
#define CAN_TX_DLC_VALOR_POS 0u
#define CAN_TX_DLC_VALOR_MSK 0x0000000Fu

/* TX_DATOS_ALTO: Bytes 0 a 3 (el 0 en 31:24) */
#define CAN_TX_DATOS_ALTO_OFS 0x14u

/* TX_DATOS_BAJO: Bytes 4 a 7 */
#define CAN_TX_DATOS_BAJO_OFS 0x18u

/* RX_ID: Identificador de la última trama recibida */
#define CAN_RX_ID_OFS 0x1Cu
#define CAN_RX_ID_VALOR_POS 0u
#define CAN_RX_ID_VALOR_MSK 0x000007FFu

/* RX_DLC: Bytes de la última trama recibida */
#define CAN_RX_DLC_OFS 0x20u
#define CAN_RX_DLC_VALOR_POS 0u
#define CAN_RX_DLC_VALOR_MSK 0x0000000Fu

/* RX_DATOS_ALTO: Bytes 0 a 3 recibidos */
#define CAN_RX_DATOS_ALTO_OFS 0x24u

/* RX_DATOS_BAJO: Bytes 4 a 7 recibidos */
#define CAN_RX_DATOS_BAJO_OFS 0x28u

/* acceso: base es la dirección del periférico para el procesador */
#define CAN_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CAN_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CAN_PON(c, x) (((uint32_t)(x) << (c##_POS)) & (c##_MSK))

/* 0 si en base hay un can de esta versión; -1 si no */
int can_comprueba(uintptr_t base);
void can_dispara_ctrl_envia(uintptr_t base);
uint32_t can_ctrl_irq_en(uintptr_t base);
void can_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t can_estado_pend(uintptr_t base);
uint32_t can_estado_hecho(uintptr_t base);
void can_borra_estado_hecho(uintptr_t base);
uint32_t can_estado_perdido(uintptr_t base);
void can_borra_estado_perdido(uintptr_t base);
uint32_t can_estado_rx(uintptr_t base);
void can_borra_estado_rx(uintptr_t base);
uint32_t can_estado_err(uintptr_t base);
void can_borra_estado_err(uintptr_t base);
uint32_t can_tx_id_valor(uintptr_t base);
void can_pon_tx_id_valor(uintptr_t base, uint32_t v);
uint32_t can_tx_dlc_valor(uintptr_t base);
void can_pon_tx_dlc_valor(uintptr_t base, uint32_t v);
uint32_t can_tx_datos_alto_valor(uintptr_t base);
void can_pon_tx_datos_alto_valor(uintptr_t base, uint32_t v);
uint32_t can_tx_datos_bajo_valor(uintptr_t base);
void can_pon_tx_datos_bajo_valor(uintptr_t base, uint32_t v);
uint32_t can_rx_id_valor(uintptr_t base);
uint32_t can_rx_dlc_valor(uintptr_t base);
uint32_t can_rx_datos_alto_valor(uintptr_t base);
uint32_t can_rx_datos_bajo_valor(uintptr_t base);

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) {
        return -1;
    }

    CAN_REG(base, CAN_CTRL_OFS) |= CAN_PON(CAN_CTRL_ENVIA_POS, (CAN_CTRL_ENVIA_MSK | 1));

    CAN_REG(base, CAN_TX_ID_OFS) = (id << CAN_TX_ID_VALOR_POS);
    CAN_REG(base, CAN_TX_DLC_OFS) = n;

    uint32_t alto = *datos;
    alto |= (*datos + 4) << 24;
    CAN_REG(base, CAN_TX_DATOS_ALTO_OFS) = alto;

    uint32_t bajo = (*datos + 1);
    bajo |= (*datos + 2) << 8;
    CAN_REG(base, CAN_TX_DATOS_BAJO_OFS) = bajo;

    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (!can_estado_rx(base)) {
        return -1;
    }

    *id = can_tx_id_valor(base);
    int n = can_tx_dlc_valor(base);

    uint32_t alto = can_tx_datos_alto_valor(base);
    datos[0] = (alto >> 24) & 0xFF;
    datos[1] = (alto >> 16) & 0xFF;
    datos[2] = (alto >> 8) & 0xFF;
    datos[3] = alto & 0xFF;

    uint32_t bajo = can_tx_datos_bajo_valor(base);
    datos[4] = (bajo >> 24) & 0xFF;
    datos[5] = (bajo >> 16) & 0xFF;
    datos[6] = (bajo >> 8) & 0xFF;
    datos[7] = bajo & 0xFF;

    can_borra_estado_rx(base);

    return n;
}
#endif
