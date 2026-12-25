#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <unistd.h>
#include "fir_hls.h"

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base_hex>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoull(argv[1], NULL, 16);
    
    if (fir_hls_comprueba(base) == -1) {
        fprintf(stderr, "La dirección no corresponde a un fir_hls.\n");
        return EXIT_FAILURE;
    }

    // Habilitar la interrupción de fin
    fir_hls_pon_gie_gie(base, FIR_HLS_GIE_GIE_MSK);
    fir_hls_pon_ier_ap_done(base, FIR_HLS_IER_AP_DONE_MSK);

    // Poner CTRL.AUTO_RESTART a 1
    fir_hls_pon_ctrl_auto_restart(base, FIR_HLS_CTRL_AUTO_RESTART_MSK);

    // Disparar AP_START
    fir_hls_dispara_ctrl_ap_start(base);

    // Esperar a que se active la interrupción de fin
    while (1) {
        if ((fir_hls_isr_ap_done(base) & FIR_HLS_ISR_AP_DONE_MSK) == FIR_HLS_ISR_AP_DONE_MSK) {
            break;
        }
        // Opcional: esperar un ciclo de reloj o una pequeña pausa
        usleep(1000); // Espera 1 microsegundo (ajusta según sea necesario)
    }

    // Borra la interrupción de fin
    fir_hls_borra_isr_ap_done(base);

    return EXIT_SUCCESS;
}
