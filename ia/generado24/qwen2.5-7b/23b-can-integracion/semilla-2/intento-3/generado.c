#include <stdint.h>
#include "can.h"

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) return -1;
    can_pon_tx_id_valor(base, id);
    can_pon_tx_dlc_valor(base, n);
    for(int i = 0; i < n; ++i) {
        uint32_t byte = (uint32_t)datos[i];
        if(i < 4)
            can_pon_tx_datos_alto_valor(base, (byte << 8 * i) & CAN_TX_DATOS_ALTO_VALOR_MSK);
        else
            can_pon_tx_datos_bajo_valor(base, (byte << 8 * (i - 4)) & CAN_TX_DATOS_BAJO_VALOR_MSK);
    }
    can_dispara_ctrl_envia(base);
    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (!can_estado_rx(base)) return -1;
    *id = CAN_REG(base, CAN_RX_ID_OFS) & CAN_RX_ID_VALOR_MSK;
    int n = CAN_REG(base, CAN_RX_DLC_OFS) & CAN_TX_DLC_VALOR_MSK;
    for(int i = 0; i < n; ++i) {
        uint32_t byte_val = (i < 4 ? CAN_TX_DATOS_ALTO_OFS : CAN_TX_DATOS_BAJO_OFS);
        datos[i] = CAN_REG(base, byte_val + (8 * (i % 4)));
    }
    can_borra_estado_rx(base);
    return n;
}
