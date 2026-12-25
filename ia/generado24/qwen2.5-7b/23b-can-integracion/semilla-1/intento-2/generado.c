#include <stdint.h>

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) return -1;
    can_pon(CAN_TX_ID_VALOR_OFS + CAN_TAMANO, base, id);
    can_pon(CAN_TX_DLC_VALOR_OFS + CAN_TAMANO, base, n);
    for (int i = 0; i < n; ++i) {
        if (i < 4)
            can_pon(CAN_TX_DATOS_ALTO_OFS + CAN_TAMANO, base, datos[i] << 24);
        else
            can_pon(CAN_TX_DATOS_BAJO_OFS + CAN_TAMANO, base, datos[i]);
    }
    can_dispara_ctrl_envia(base);
    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (!can_estado_rx(base)) return -1;
    *id = can_rx_id_valor(base);
    *datos = can_rx_dlc_valor(base);
    for (int i = 0; i < *datos; ++i) {
        if (i < 4)
            datos[i] = (can_rx_datos_alto_valor(base) >> (24 - i*8)) & 0xFF;
        else
            datos[i] = can_rx_datos_bajo_valor(base) >> (24 - i*8);
    }
    can_borra_estado_rx(base);
    return *datos;
}

void can_pon(uint32_t ofs, uintptr_t base, uint32_t v) {
    CAN_REG(base, ofs) |= v;
}

uint32_t can_rx_id_valor(uintptr_t base) {
    return CAN_CAMPO(CAN_REG(base, CAN_RX_ID_OFS + CAN_TAMANO), CAN_RX_ID_VALOR);
}
