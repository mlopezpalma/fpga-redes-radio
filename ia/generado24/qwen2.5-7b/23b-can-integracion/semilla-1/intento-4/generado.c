#include <stdint.h>

#define CAN_TAMANO 0x40u

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) return -1;
    CAN_REG(base, CAN_TX_ID_OFS + CAN_TAMANO) = id;
    CAN_REG(base, CAN_TX_DLC_OFS + CAN_TAMANO) = n;
    for (int i = 0; i < n; ++i) {
        if (i < 4)
            CAN_REG(base, CAN_TX_DATOS_ALTO_OFS + CAN_TAMANO) |= datos[i] << 24;
        else
            CAN_REG(base, CAN_TX_DATOS_BAJO_OFS + CAN_TAMANO) |= datos[i];
    }
    can_dispara_ctrl_envia(base);
    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (!can_estado_rx(base)) return -1;
    *id = CAN_REG(base, CAN_RX_ID_OFS + CAN_TAMANO) & CAN_TX_ID_VALOR_MSK >> CAN_TX_ID_VALOR_POS;
    *datos = CAN_REG(base, CAN_RX_DLC_OFS + CAN_TAMANO) & CAN_TX_DLC_VALOR_MSK >> CAN_TX_DLC_VALOR_POS;
    for (int i = 0; i < *datos; ++i) {
        if (i < 4)
            datos[i] = (CAN_REG(base, CAN_RX_DATOS_ALTO_OFS + CAN_TAMANO) >> (24 - i*8)) & 0xFF;
        else
            datos[i] = (CAN_REG(base, CAN_RX_DATOS_BAJO_OFS + CAN_TAMANO) >> (24 - i*8)) & 0xFF;
    }
    can_borra_estado_rx(base);
    return *datos;
}

void can_dispara_ctrl_envia(uintptr_t base) {
    CAN_REG(base, CAN_CTRL_OFS + CAN_TAMANO) |= 1 << CAN_CTRL_ENVIA_POS;
}

uint32_t can_ctrl_irq_en(uintptr_t base) {
    return CAN_REG(base, CAN_CTRL_OFS + CAN_TAMANO);
}

void can_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    CAN_REG(base, CAN_CTRL_OFS + CAN_TAMANO) |= v;
}

uint32_t can_estado_pend(uintptr_t base) {
    return CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) & CAN_ESTADO_PEND_MSK >> CAN_ESTADO_PEND_POS;
}

void can_borra_estado_hecho(uintptr_t base) {
    CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) |= 1 << CAN_ESTADO_HECHO_POS;
}

uint32_t can_estado_perdido(uintptr_t base) {
    return CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) & CAN_ESTADO_PERDIDO_MSK >> CAN_ESTADO_PERDIDO_POS;
}

void can_borra_estado_perdido(uintptr_t base) {
    CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) |= 1 << CAN_ESTADO_PERDIDO_POS;
}

uint32_t can_estado_rx(uintptr_t base) {
    return CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) & CAN_ESTADO_RX_MSK >> CAN_ESTADO_RX_POS;
}

void can_borra_estado_rx(uintptr_t base) {
    CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) |= 1 << CAN_ESTADO_RX_POS;
}

uint32_t can_estado_err(uintptr_t base) {
    return CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) & CAN_ESTADO_ERR_MSK >> CAN_ESTADO_ERR_POS;
}

void can_borra_estado_err(uintptr_t base) {
    CAN_REG(base, CAN_ESTADO_OFS + CAN_TAMANO) |= 1 << CAN_ESTADO_ERR_POS;
}

uint32_t can_tx_id_valor(uintptr_t base) {
    return CAN_REG(base, CAN_TX_ID_OFS + CAN_TAMANO) & CAN_TX_ID_VALOR_MSK >> CAN_TX_ID_VALOR_POS;
}

void can_pon_tx_id_valor(uintptr_t base, uint32_t v) {
    CAN_REG(base, CAN_TX_ID_OFS + CAN_TAMANO) = (CAN_REG(base, CAN_TX_ID_OFS + CAN_TAMANO) & ~CAN_TX_ID_VALOR_MSK) | (v << CAN_TX_ID_VALOR_POS);
}

uint32_t can_tx_dlc_valor(uintptr_t base) {
    return CAN_REG(base, CAN_TX_DLC_OFS + CAN_TAMANO) & CAN_TX_DLC_VALOR_MSK >> CAN_TX_DLC_VALOR_POS;
}

void can_pon_tx_dlc_valor(uintptr_t base, uint32_t v) {
    CAN_REG(base, CAN_TX_DLC_OFS + CAN_TAMANO) = (CAN_REG(base, CAN_TX_DLC_OFS + CAN_TAMANO) & ~CAN_TX_DLC_VALOR_MSK) | (v << CAN_TX_DLC_VALOR_POS);
}

uint32_t can_tx_datos_alto_valor(uintptr_t base) {
    return CAN_REG(base, CAN_TX_DATOS_ALTO_OFS + CAN_TAMANO) & 0xFF000000;
}

void can_pon_tx_datos_alto_valor(uintptr_t base, uint32_t v) {
    CAN_REG(base, CAN_TX_DATOS_ALTO_OFS + CAN_TAMANO) = (CAN_REG(base, CAN_TX_DATOS_ALTO_OFS + CAN_TAMANO) & 0x00FFFFFF) | (v << 24);
}

uint32_t can_tx_datos_bajo_valor(uintptr_t base) {
    return CAN_REG(base, CAN_TX_DATOS_BAJO_OFS + CAN_TAMANO) & 0xFF;
}

void can_pon_tx_datos_bajo_valor(uintptr_t base, uint32_t v) {
    CAN_REG(base, CAN_TX_DATOS_BAJO_OFS + CAN_TAMANO) = (CAN_REG(base, CAN_TX_DATOS_BAJO_OFS + CAN_TAMANO) & 0xFFFFFF00) | (v);
}

uint32_t can_rx_id_valor(uintptr_t base) {
    return CAN_REG(base, CAN_RX_ID_OFS + CAN_TAMANO) & CAN_RX_ID_VALOR_MSK >> CAN_RX_ID_VALOR_POS;
}

uint32_t can_rx_dlc_valor(uintptr_t base) {
    return CAN_REG(base, CAN_RX_DLC_OFS + CAN_TAMANO) & CAN_RX_DLC_VALOR_MSK >> CAN_RX_DLC_VALOR_POS;
}

uint32_t can_rx_datos_alto_valor(uintptr_t base) {
    return CAN_REG(base, CAN_RX_DATOS_ALTO_OFS + CAN_TAMANO) & 0xFF000000;
}

uint32_t can_rx_datos_bajo_valor(uintptr_t base) {
    return CAN_REG(base, CAN_RX_DATOS_BAJO_OFS + CAN_TAMANO) & 0xFF;
}

void CAN_REG(uintptr_t base, uint32_t ofs) {
    *(volatile uint32_t *)((uintptr_t)(base) + (ofs));
}
