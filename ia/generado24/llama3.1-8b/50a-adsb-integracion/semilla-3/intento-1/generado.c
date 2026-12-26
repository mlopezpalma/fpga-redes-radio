#include <stdint.h>
#include "ip/sw/adsb.h"

int adsb_inicia(uintptr_t base, unsigned umbral) {
    // Comprueba el ID del periférico
    if (ADSB_ID != adsb_comprueba(base)) {
        return -1;
    }

    // Escribe UMBRAL en el periférico
    adsb_pon_umbral_valor(base, umbral);

    // Borra MSG y DESB en el periférico
    adsb_borra_estado_msg(base);
    adsb_borra_estado_desb(base);

    // Pone CTRL.IRQ_EN a 1 en el periférico
    adsb_pon_ctrl_irq_en(base, ADSB_CTRL_IRQ_EN_MSK);

    return 0;
}

int adsb_atiende(uintptr_t base) {
    uint32_t estado = adsb_estado_desb(base);
    if (estado & ADSB_ESTADO_DESB_MSK) {
        // Si DESB está a 1 lo borra y devuelve -1
        adsb_borra_estado_desb(base);
        return -1;
    }

    estado = adsb_estado_msg(base);
    if (estado & ADSB_ESTADO_MSG_MSK) {
        // Si MSG está a 1 lo borra y devuelve la OCUPACION del FIFO
        adsb_borra_estado_msg(base);
        return adsb_ocupacion_valor(base);
    }

    // Si no, devuelve 0
    return 0;
}
