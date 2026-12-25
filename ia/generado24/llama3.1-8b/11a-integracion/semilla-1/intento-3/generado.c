#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <time.h>

#include "fir_hls.h"

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Uso: %s <base>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (!fir_hls_comprueba(base)) {
        printf("No hay un fir_hls de esta versión en la base %p\n", (void*)base);
        return EXIT_FAILURE;
    }

    // Pone CTRL.AUTO_RESTART a 1
    fir_hls_pon_ctrl_auto_restart(base, 1);

    // Dispara AP_START
    fir_hls_dispara_ctrl_ap_start(base);

    // Habilita la interrupción de fin (GIE y IER.AP_DONE)
    fir_hls_pon_gie_gie(base, 1);
    fir_hls_pon_ier_ap_done(base, 1);

    while (1) {
        // Espera AP_DONE sondeando ISR.AP_DONE o con UIO
        if (fir_hls_isr_ap_done(base)) {
            printf("AP_DONE\n");
            break;
        }

        usleep(1000); // Pausa para evitar consumo de CPU
    }

    // Borra AP_DONE
    fir_hls_borra_isr_ap_done(base);

    return EXIT_SUCCESS;
}
