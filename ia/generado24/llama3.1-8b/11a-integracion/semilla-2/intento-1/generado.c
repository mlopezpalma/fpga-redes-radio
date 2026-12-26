#include <stdio.h>
#include <stdint.h>
#include <fcntl.h>
#include <unistd.h>
#include "fir_hls.h"

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Uso: %s <base_hex>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    uint32_t *ctrl = FIR_HLS_REG(base, FIR_HLS_CTRL_OFS);
    uint32_t *gie = FIR_HLS_REG(base, FIR_HLS_GIE_OFS);
    uint32_t *ier = FIR_HLS_REG(base, FIR_HLS_IER_OFS);
    uint32_t *isr = FIR_HLS_REG(base, FIR_HLS_ISR_OFS);

    // Pone CTRL.AUTO_RESTART a 1
    fir_hls_pon_ctrl_auto_restart(base, 1);

    // Dispara AP_START
    fir_hls_dispara_ctrl_ap_start(base);

    // Habilita la interrupción de fin (GIE y IER.AP_DONE)
    fir_hls_pon_gie_gie(base, 1);
    fir_hls_pon_ier_ap_done(base, 1);

    // Espera AP_DONE
    while (!fir_hls_isr_ap_done(base)) {
        usleep(1000); // 1ms
    }

    // Borra AP_DONE
    fir_hls_borra_isr_ap_done(base);

    return 0;
}
