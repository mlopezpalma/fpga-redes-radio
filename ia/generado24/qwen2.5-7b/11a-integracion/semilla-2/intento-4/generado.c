#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <fcntl.h>
#include <sys/mman.h>

int fir_hls_comprueba(uintptr_t base) {
    // Implementación simple de la función de comprobación (puedes implementarla o omitirla según sea necesario)
    return 1; // Simulamos que siempre es un fir_hls
}

void fir_hls_dispara_ctrl_ap_start(uintptr_t base) {
    uint32_t ctrl = FIR_HLS_REG(base, FIR_HLS_CTRL_OFS);
    FIR_HLS_REG(base, FIR_HLS_CTRL_OFS) = (ctrl | FIR_HLS_CTRL_AP_START_MSK);
}

uint32_t fir_hls_isr_ap_done(uintptr_t base) {
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_ISR_OFS), FIR_HLS_ISR_AP_DONE_POS) & FIR_HLS_ISR_AP_DONE_MSK;
}

void fir_hls_borra_isr_ap_done(uintptr_t base) {
    uint32_t isr = FIR_HLS_REG(base, FIR_HLS_ISR_OFS);
    FIR_HLS_REG(base, FIR_HLS_ISR_OFS) = (isr | FIR_HLS_ISR_AP_DONE_MSK);
}

void fir_hls_pon_gie_gie(uintptr_t base, uint32_t v) {
    uint32_t gie = FIR_HLS_REG(base, FIR_HLS_GIE_OFS);
    FIR_HLS_REG(base, FIR_HLS_GIE_OFS) = (gie | v);
}

void fir_hls_pon_ier_ap_done(uintptr_t base, uint32_t v) {
    uint32_t ier = FIR_HLS_REG(base, FIR_HLS_IER_OFS);
    FIR_HLS_REG(base, FIR_HLS_IER_OFS) = (ier | v);
}

void fir_hls_pon_ctrl_auto_restart(uintptr_t base, uint32_t v) {
    uint32_t ctrl = FIR_HLS_REG(base, FIR_HLS_CTRL_OFS);
    FIR_HLS_REG(base, FIR_HLS_CTRL_OFS) = (ctrl | v);
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <base_address>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);

    // Comprueba si el fir_hls está en la dirección proporcionada
    if (fir_hls_comprueba(base) == -1) {
        fprintf(stderr, "No es un fir_hls\n");
        return 1;
    }

    // Habilita la interrupción global
    fir_hls_pon_gie_gie(base, 0x00000001);

    // Habilita la interrupción de fin en el IER
    fir_hls_pon_ier_ap_done(base, 0x00000001);

    // Pone CTRL.AUTO_RESTART a 1
    fir_hls_pon_ctrl_auto_restart(base, 0x00000080);

    // Dispara AP_START
    fir_hls_dispara_ctrl_ap_start(base);

    // Espera hasta que AP_DONE esté en 1
    while (fir_hls_isr_ap_done(base) == 0) {
        // Puedes hacer algo aquí mientras espera, o simplemente sondear la interrupción
    }

    // Borra el registro de interrupciones
    fir_hls_borra_isr_ap_done(base);

    return 0;
}
