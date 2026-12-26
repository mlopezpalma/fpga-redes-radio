#include "can.h"

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) {
        return -1;
    }
    
    CAN_REG(base, CAN_CTRL_OFS) |= CAN_PON(CAN_CTRL_ENVIA_POS, 1);
    
    CAN_REG(base, CAN_TX_ID_OFS) = (id << CAN_TX_ID_VALOR_POS) & CAN_TX_ID_VALOR_MSK;
    CAN_REG(base, CAN_TX_DLC_OFS) = n & CAN_TX_DLC_VALOR_MSK;
    
    for (int i = 0; i < n; i++) {
        uint32_t alto = (datos[i] << 24);
        uint32_t bajo = datos[i];
        CAN_REG(base, CAN_TX_DATOS_ALTO_OFS) = alto;
        CAN_REG(base, CAN_TX_DATOS_BAJO_OFS) = bajo;
    }
    
    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (can_estado_rx(base)) {
        *id = can_rx_id_valor(base);
        int n = can_rx_dlc_valor(base);
        
        for (int i = 0; i < n; i++) {
            datos[i] = (CAN_REG(base, CAN_RX_DATOS_ALTO_OFS) >> 24) & 0xFF;
            base += 1;
        }
        
        can_borra_estado_rx(base);
        return n;
    } else {
        return -1;
    }
}
