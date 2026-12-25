#include <stdint.h>

int udp_tx_envia(uintptr_t base, const uint8_t *carga, int n) {
    // Comprueba el ID
    if (udp_tx_comprueba(base) == -1)
        return -1;

    // Espera a que ESTADO.OCUPADO sea 0
    while (udp_tx_estado_ocupado(base));

    // Comprueba si n excede LONGITUD
    uint32_t longitud = udp_tx_longitud_valor(base);
    if (n > longitud)
        return -1;

    // Escribe los n bytes de la carga
    for (int i = 0; i < n; ++i) {
        udp_tx_pon_carga_dato(UDP_TX_CARGA_DATO_POS, *carga++);
        udp_tx_dispara_carga_escribe(base);
    }

    // Llena el resto con ceros
    while (n < longitud) {
        udp_tx_pon_carga_dato(UDP_TX_CARGA_DATO_POS, 0);
        udp_tx_dispara_carga_escribe(base);
        ++n;
    }

    // Dispara CTRL.ENVIA
    udp_tx_dispara_ctrl_envia(base);

    return -1; // Esto debería ser 0 si el envío fue exitoso, pero se devuelve -1 según la especificación.
}
