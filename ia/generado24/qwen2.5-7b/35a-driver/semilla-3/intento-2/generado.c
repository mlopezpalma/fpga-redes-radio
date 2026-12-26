#include "udp_tx.h"

int udp_envia(uintptr_t base, const uint8_t *carga, int n) {
    if (n > UDP_TX_LONGITUD_RESET) return -1;

    while (udp_tx_estado_ocupado(base)) {}

    for (int i = 0; i < n; ++i) {
        udp_tx_pon_carga_dato(base, carga[i]);
        udp_tx_dispara_carga_escribe(base);
    }

    while (udp_tx_estado_ocupado(base)) {}

    udp_tx_dispara_ctrl_envia(base);

    return 0;
}
