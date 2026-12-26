#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <sys/mman.h>

#include "fir_hls.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base_hex>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (!fir_hls_comprueba(base)) {
        fprintf(stderr, "Dirección no es un fir_hls.\n");
        return 1;
    }

    // Habilitar la interrupción de fin
    fir_hls_pon_gie_gie(base, FIR_HLS_GIE_GIE_MSK);
    fir_hls_pon_ier_ap_done(base, FIR_HLS_IER_AP_DONE_MSK);

    // Establecer AUTO_RESTART a 1
    fir_hls_pon_ctrl_auto_restart(base, FIR_HLS_CTRL_AUTO_RESTART_MSK);

    // Disparar AP_START
    fir_hls_dispara_ctrl_ap_start(base);

    // Esperar hasta que se complete la operación
    while (FIR_HLS_CAMPO(fir_hls_ctrl_ap_done(base), FIR_HLS_CTRL_AP_DONE) == 0) {
        // Opcional: leer ISR.AP_READY para optimizar
        if (FIR_HLS_CAMPO(fir_hls_isr_ap_ready(base), FIR_HLS_ISR_AP_READY_MSK)) {
            fir_hls_borra_isr_ap_ready(base);
        }
    }

    // Borrar la interrupción de fin
    fir_hls_borra_isr_ap_done(base);

    return 0;
}
