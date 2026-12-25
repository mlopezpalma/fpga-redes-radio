#include <stdint.h>
#include "costas.h"

int costas_arranca(uintptr_t base, int qpsk, uint32_t fcw0) {
    if (costas_comprueba(base) == -1) return -1;

    uint32_t ctrl = costas_ctrl_en(base);
    if (!(COSTAS_CAMPO(ctrl, COSTAS_CTRL_EN_MSK))) {
        costas_pon_ctrl_en(base, 1);
    }

    if (qpsk) {
        uint32_t qpsk_field = costas_ctrl_qpsk(base);
        if (!(COSTAS_CAMPO(qpsk_field, COSTAS_CTRL_QPSK_MSK))) {
            costas_pon_ctrl_qpsk(base, qpsk_field | COSTAS_CTRL_QPSK_MSK);
        }
    } else {
        uint32_t qpsk_field = costas_ctrl_qpsk(base);
        if (COSTAS_CAMPO(qpsk_field, COSTAS_CTRL_QPSK_MSK)) {
            costas_pon_ctrl_qpsk(base, qpsk_field & ~COSTAS_CTRL_QPSK_MSK);
        }
    }

    uint32_t fcw0_reg = costas_fcw0_valor(base);
    if (fcw0_reg != fcw0) {
        costas_pon_fcw0_valor(base, fcw0);
    }

    costas_pon_ctrl_en(base, 1);

    return 0;
}

double costas_desvio_hz(uintptr_t base, double fs_hz) {
    uint32_t frec = costas_frec_valor(base);
    return (frec * fs_hz) / 4294967296.0;
}
