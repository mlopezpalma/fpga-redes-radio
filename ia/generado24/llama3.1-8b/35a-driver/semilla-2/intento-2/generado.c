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
    udp_tx_pon_longitud_valor(base, longitud);

    // Pulsa CTRL.ENVIA para enviar la trama
    udp_tx_dispara_ctrl_envia(base);

    return 0;
}

int udp_tx_borra_ctrl_envia(uintptr_t base) {
    UDP_TX_REG(base, UDP_TX_CTRL_OFS) &= ~UDP_TX_CTRL_ENVIA_MSK;
    return 0;
}

uint32_t udp_tx_pon_estado_ocupado(uintptr_t base) {
    uint32_t valor = UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_ESTADO_OFS), UDP_TX_ESTADO_OCUPADO);
    if (valor == 0)
        UDP_TX_REG(base, UDP_TX_ESTADO_OFS) |= UDP_TX_PON(UDP_TX_ESTADO_OCUPADO_MSK, 1);
    return valor;
}

void udp_tx_pon_estado_ocupado(uintptr_t base, uint32_t v) {
    UDP_TX_REG(base, UDP_TX_ESTADO_OFS) &= ~UDP_TX_ESTADO_OCUPADO_MSK;
    UDP_TX_REG(base, UDP_TX_ESTADO_OFS) |= UDP_TX_PON(UDP_TX_ESTADO_OCUPADO_MSK, v);
}

uint32_t udp_tx_pon_longitud_valor(uintptr_t base, uint32_t v) {
    UDP_TX_REG(base, UDP_TX_LONGITUD_OFS) &= ~UDP_TX_LONGITUD_VALOR_MSK;
    UDP_TX_REG(base, UDP_TX_LONGITUD_OFS) |= UDP_TX_PON(UDP_TX_LONGITUD_VALOR_MSK, v);
    return 0;
}
