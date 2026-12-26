#include <stdint.h>
#include "can.h"

int can_envia(uintptr_t base, uint16_t id, const uint8_t *datos, int n) {
    if (n > 8 || id > 0x7FF || CAN_ESTADO_PEND_MSK & CAN_REG(base, CAN_ESTADO_OFS)) return -1;
    CAN_ Pon_TX_ID_VALOR(base, id);
    CAN_ Pon_TX_DLC_VALOR(base, n);
    uint32_t dato = 0;
    for (int i = 0; i < n; ++i) {
        dato |= ((uint32_t)datos[i] << (8 * (n - 1 - i)));
    }
    CAN_ Pon_TX_DATOS_ALTO_VALOR(base, dato);
    CAN_Dispara_CTRL_ENVIA(base);
    return 0;
}

int can_recibe(uintptr_t base, uint16_t *id, uint8_t *datos) {
    if (CAN_ESTADO_RX_MSK & CAN_REG(base, CAN_ESTADO_OFS)) {
        *id = CAN_TX_ID_VALOR(base);
        int n = CAN_TX_DLC_VALOR(base);
        for (int i = 0; i < n; ++i) {
            datos[i] = ((uint8_t*)(&CAN_TX_DATOS_ALTO_VALOR(base)))[3 - i];
        }
        CAN_Borra_ESTADO_RX(base);
        return n;
    }
    return -1;
}
