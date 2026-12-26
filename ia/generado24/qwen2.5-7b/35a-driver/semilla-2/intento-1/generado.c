#include "udp_tx.h"

int udp_envia(uintptr_t base, const uint8_t *carga, int n) {
    if (n > UDP_TX_LONGITUD_RESET) return -1;

    while (UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_ESTADO_OFS), UDP_TX_ESTADO_OCUPADO_MSK)) {}

    uint32_t longitud = UDP_TX_REG(base, UDP_TX_LONGITUD_OFS);
    for (int i = 0; i < n; ++i) {
        udp_tx_pon_carga_dato(base, *carga++);
        udp_tx_dispara_carga_escribe(base);
        longitud++;
    }
    while (longitud < n) {
        udp_tx_pon_carga_dato(base, 0);
        udp_tx_dispara_carga_escribe(base);
        longitud++;
    }

    udp_tx_pon_carga_dir(base, UDP_TX_CARGA_DIR_MSK >> 8); // Assuming direction is always set to some valid value
    udp_tx_dispara_carga_escribe(base);

    udp_tx_dispara_ctrl_envia(base);

    return 0;
}
