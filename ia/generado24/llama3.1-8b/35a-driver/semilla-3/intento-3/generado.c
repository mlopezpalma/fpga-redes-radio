#include "sw/udp_tx.h"

int udp_envia(uintptr_t base, const uint8_t *carga, int n) {
    // Comprobamos si el ID coincide con el definido en UDP_TX_ID
    if (udp_tx_comprueba(base) != 0) {
        return -1;
    }

    // Esperamos a que ESTADO.OCUPADO sea 0
    while (udp_tx_estado_ocupado(base)) {}

    // Calculamos la longitud de carga, redondeando al múltiplo de 4 si es impar
    int longitud = n + (n % 4 != 0 ? 3 - (n % 4) : 0);

    // Si la longitud excede UDP_TX_LONGITUD, devolvemos un error
    if (longitud > udp_tx_longitud_valor(base)) {
        return -1;
    }

    // Preparamos la carga en CARGA (DATO, DIR y ESCRIBE a la vez)
    for (int i = 0; i < longitud; ++i) {
        uint32_t dato = carga[i] ? carga[i] : 0;
        udp_tx_pon_carga_dato(base,dato);
        if (i == longitud - 1) { // último byte
            udp_tx_pon_carga_dir(base, UDP_TX_CARGA_DIR_MSK); // dirección máxima
        } else {
            udp_tx_pon_carga_dir(base, i % 4 != 0 ? UDP_TX_CARGA_DIR_MSK : 0);
        }
        if (i == longitud - 1) { // último byte
            udp_tx_dispara_carga_escribe(base); // ESCRIBE a la vez
        } else {
            udp_tx_borra_estado_fin(base); // no es necesario
        }
    }

    // Pulso CTRL.ENVIA
    udp_tx_dispara_ctrl_envia(base);

    return 0;
}
