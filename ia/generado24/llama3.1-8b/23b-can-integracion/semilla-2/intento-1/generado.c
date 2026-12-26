#include <stdint.h>
#include "can.h"

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || can_estado_pend(base)) {
        return -1;
    }

    CAN_REG(base, CAN_CTRL_OFS) |= CAN_PON(CAN_CTRL_ENVIA_POS, 1);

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
