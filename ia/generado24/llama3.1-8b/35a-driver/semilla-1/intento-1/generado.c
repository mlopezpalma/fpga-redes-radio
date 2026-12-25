#include "sw/udp_tx.h"

int udp_envia(uintptr_t base, const uint8_t *carga, int n) {
    if (n > UDP_TX_LONGITUD_RESET) return -1;

    // Comprobamos el ID antes de enviar la trama
    if (udp_tx_comprueba(base) != 0) return -1;

    // Establecemos el estado como OCUPADO a 0
    uint32_t estado = UDP_TX_REG(base, UDP_TX_ESTADO_OFS);
    udp_tx_borra_estado_fin(base);

    // Calculamos la longitud de la carga (n bytes o menos)
    int longitud = n <= UDP_TX_LONGITUD_RESET ? n : UDP_TX_LONGITUD_RESET;

    // Establecemos el campo CARGA con los datos
    uint32_t carga_dato, carga_dir;
    for (int i = 0; i < longitud; i++) {
        carga_dato = carga[i];
        carga_dir = (i == 0) ? UDP_TX_CARGA_ESCRIBE_MSK : 0;

        // Establecemos el campo CARGA con los datos y la dirección
        udp_tx_pon_carga_dato(base, carga_dato);
        udp_tx_pon_carga_dir(base, carga_dir);

        // Pulso CTRL.ENVIA para enviar la trama
        udp_tx_dispara_ctrl_envia(base);
    }

    return 0;
}
