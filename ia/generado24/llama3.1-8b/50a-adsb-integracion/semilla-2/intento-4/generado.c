#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// Incluye la cabecera generada ip/sw/adbs.h
#include "ip/sw/adbs.h"

int main() {
    // Simula el mapa con un vector de tamaño ADSB_TAMANO
    uint32_t base = (uintptr_t)malloc(ADSB_TAMANO);

    // Inicializa los campos del periférico
    adsb_inicia(base, ADSB_UMBRAL_RESET);

    // Simula interrupciones y llama a adsb_atiende()
    for (int i = 0; i < 10; i++) {
        int result = adsb_atiende(base);
        printf("Interrupción %d: resultado = %d\n", i, result);
    }

    // Liberar memoria
    free(base);

    return 0;
}

// Funciones del driver ADS-B

int adsb_inicia(uintptr_t base, unsigned umbral) {
    // Comprueba el ID del periférico
    if (ADSB_ID != adsb_comprueba(base)) return -1;

    // Escribe UMBRAL con valor de entrada
    adsb_pon_umbral_valor(base, umbral);

    // Borra MSG y DESB
    adsb_borra_estado_msg(base);
    adsb_borra_estado_desb(base);

    // Pone CTRL.IRQ_EN a 1
    adsb_pon_ctrl_irq_en(base, ADSB_PON(ADSB_CTRL_IRQ_EN_MSK, 1));

    return 0;
}

int adsb_atiende(uintptr_t base) {
    // Si DESB está a 1 lo borra y devuelve -1
    if (adsb_estado_desb(base)) {
        adsb_borra_estado_desb(base);
        return -1;
    }

    // Si MSG está a 1 lo borra y devuelve la OCUPACION del FIFO (mensajes que quedan por leer)
    if (adsb_estado_msg(base)) {
        adsb_borra_estado_msg(base);
        return adsb_ocupacion_valor(base);
    }

    // Si no, devuelve 0
    return 0;
}
