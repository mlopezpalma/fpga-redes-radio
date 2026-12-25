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
        // Establece el dato en CARGA
        uint32_t valor_carga = UDP_TX_CARGA_DATO_MSK * (*carga++) << UDP_TX_CARGA_DATO_POS;
        udp_tx_pon_carga_dato(base, valor_carga);
        // Dispara la escritura de CARGA
        udp_tx_dispara_carga_escribe(base);
    }

    // Llena el resto con ceros
    while (n < longitud) {
        // Establece el dato en CARGA a 0
        uint32_t valor_carga = UDP_TX_CARGA_DATO_MSK * 0 << UDP_TX_CARGA_DATO_POS;
        udp_tx_pon_carga_dato(base, valor_carga);
        // Dispara la escritura de CARGA
        udp_tx_dispara_carga_escribe(base);
        ++n;
    }

    // Dispara CTRL.ENVIA
    udp_tx_dispara_ctrl_envia(base);

    return -1; // Esto debería ser 0 si el envío fue exitoso, pero se devuelve -1 según la especificación.
}
