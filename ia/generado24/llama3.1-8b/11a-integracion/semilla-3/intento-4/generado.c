#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <sys/mman.h>
#include <unistd.h>
#include <sys/select.h>
#include <poll.h>
#include <time.h>
#include "fir_hls.h"

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Usage: %s <base>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (!fir_hls_comprueba(base)) {
        printf("No se encontró un FIR de esta versión en la base proporcionada.\n");
        return EXIT_FAILURE;
    }

    // Poner CTRL.AUTO_RESTART a 1
    fir_hls_pon_ctrl_auto_restart(base, 1);

    // Disparar AP_START
    fir_hls_dispara_ctrl_ap_start(base);

    // Habilitar interrupción de fin (GIE y IER.AP_DONE)
    fir_hls_pon_gie_gie(base, 1);
    fir_hls_pon_ier_ap_done(base, 1);

    // Esperar AP_DONE
    while (!fir_hls_ctrl_ap_done(base)) {
        fd_set rfds;
        struct timeval tv;

        FD_ZERO(&rfds);
        FD_SET(STDIN_FILENO, &rfds); // Establecer el descriptor de entrada estándar

        tv.tv_sec = 0; // Esperar un segundo
        tv.tv_usec = 0;

        if (select(STDIN_FILENO+1, &rfds, NULL, NULL, &tv) > 0) {
            printf("Hay eventos pendientes.\n");
        } else {
            printf("No hay eventos pendientes.\n");
        }

        // Otra forma de esperar un evento de dispositivo utilizando poll
        struct pollfd pfd;
        pfd.fd = STDIN_FILENO;
        pfd.events = POLLIN;

        if (poll(&pfd, 1, 100) > 0) {
            printf("Hay eventos pendientes.\n");
        } else {
            printf("No hay eventos pendientes.\n");
        }
    }

    // Borrar AP_DONE
    fir_hls_borra_isr_ap_done(base);

    return EXIT_SUCCESS;
}
