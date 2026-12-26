#include <stdint.h>
#include "can.h"

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || CAN_ESTADO_PEND_MSK & CAN_REG(base, CAN_ESTADO_OFS)) return -1;
    can_pon_tx_id_valor(base, id);
    can_pon_tx_dlc_valor(base, n);
    uint32_t dato = 0;
    for (int i = 0; i < n; ++i) {
        dato |= ((uint32_t)datos[i] << (8 * (n - 1 - i)));
    }
    can_pon_tx_datos_alto_valor(base, dato);
    can_dispara_ctrl_envia(base);
    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (CAN_ESTADO_RX_MSK & CAN_REG(base, CAN_ESTADO_OFS)) {
        *id = CAN_TX_ID_VALOR(base);
        int n = CAN_TX_DLC_VALOR(base);
        for (int i = 0; i < n; ++i) {
            datos[i] = ((uint8_t*)(&CAN_TX_DATOS_ALTO_VALOR(base)))[3 - i];
        }
        can_borra_estado_rx(base);
        return n;
    }
    return -1;
}
