#include <stdint.h>
#include "can.h"

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) return -1;
    can_pon_tx_id_valor(base, id);
    can_pon_tx_dlc_valor(base, n);
    for(int i = 0; i < n; ++i) {
        uint32_t byte = (uint32_t)datos[i];
        if(i < 4) can_pon_tx_datos_alto_valor(base, (byte << 8 * i) & 0x00FFFFFF);
        else      can_pon_tx_datos_bajo_valor(base, (byte << 8 * (i - 4)) & 0xFF000000);
    }
    can_dispara_ctrl_envia(base);
    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (!can_estado_rx(base)) return -1;
    *id = can_rx_id_valor(base);
    *id &= 0x7FF;
    int n = can_rx_dlc_valor(base);
    for(int i = 0; i < n; ++i) {
        uint32_t byte = (uint32_t)(i < 4 ? CAN_RX_DATOS_ALTO_OFS : CAN_RX_DATOS_BAJO_OFS);
        datos[i] = can_rx_datos_alto_valor(base, byte) >> 8 * (i % 4);
    }
    can_borra_estado_rx(base);
    return n;
}
