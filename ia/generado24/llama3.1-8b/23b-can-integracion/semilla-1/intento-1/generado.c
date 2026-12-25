#include "can.h"

void can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) {
        return -1;
    }

    // Escribir TX_ID
    CAN_REG(base, CAN_TX_ID_OFS) = CAN_PON(CAN_TX_ID_VALOR_POS, id);

    // Escribir TX_DLC
    CAN_REG(base, CAN_TX_DLC_OFS) = n;

    // Escribir TX_DATOS_ALTO y TX_DATOS_BAJO
    uint32_t datos_alto = (n > 4 ? datos[0] << 24 : 0);
    uint32_t datos_bajo = (n <= 4 ? datos[0] | ((uint8_t)(datos[1]) << 8) : 0);

    CAN_REG(base, CAN_TX_DATOS_ALTO_OFS) = datos_alto;
    CAN_REG(base, CAN_TX_DATOS_BAJO_OFS) = datos_bajo;

    // Disparar ENVIA
    can_dispara_ctrl_envia(base);
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (can_estado_rx(base)) {
        // Copiar RX_ID y RX_DLC
        *id = can_rx_id_valor(base);
        int n = can_rx_dlc_valor(base);

        // Copiar RX_DATOS_ALTO y RX_DATOS_BAJO
        uint32_t datos_alto = can_rx_datos_alto_valor(base);
        uint32_t datos_bajo = can_rx_datos_bajo_valor(base);

        for (int i = 0; i < n; i++) {
            datos[i] = (uint8_t)((datos_bajo >> ((n - 1 - i) * 8)) & 0xFF);
        }

        // Borrar RX
        can_borra_estado_rx(base);

        return n;
    } else {
        return -1;
    }
}
