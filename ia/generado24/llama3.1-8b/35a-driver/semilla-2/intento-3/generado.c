#include "sw/udp_tx.h"

int udp_envia(uintptr_t base, const uint8_t *carga, int n) {
    if (n > UDP_TX_LONGITUD_VALOR_MSK) return -1;

    // Comprueba si el ID coincide con la versión esperada
    if (udp_tx_comprueba(base) != 0) return -1;

    // Pone en cero el campo ESTADO.FIN
    udp_tx_borra_estado_fin(base);

    // Calcula la longitud de carga real, restando los bytes que no se pueden enviar
    int longitud = n < UDP_TX_LONGITUD_VALOR_MSK ? n : UDP_TX_LONGITUD_VALOR_MSK;

    // Pone en cero el campo CARGA.DATO para cada byte de carga
    for (int i = 0; i < longitud; i++) {
        udp_tx_pon_carga_dato(base, 0);
        udp_tx_pon_carga_dir(base, carga[i]);
        udp_tx_dispara_carga_escribe(base);
    }

    // Pone en cero el campo CTRL.ENVIA
    udp_tx_borra_ctrl_envia(base);

    // Pone la longitud de carga real en el campo LONGITUD.VALOR
    UDP_TX_REG(base, UDP_TX_LONGITUD_OFS) &= ~UDP_TX_LONGITUD_VALOR_MSK;
    UDP_TX_REG(base, UDP_TX_LONGITUD_OFS) |= (longitud << UDP_TX_LONGITUD_VALOR_POS);

    // Pulsa CTRL.ENVIA para enviar la trama
    udp_tx_dispara_ctrl_envia(base);

    return 0;
}

int udp_tx_borra_ctrl_envia(uintptr_t base) {
    UDP_TX_REG(base, UDP_TX_CTRL_OFS) &= ~UDP_TX_CTRL_ENVIA_MSK;
    return 0;
}
