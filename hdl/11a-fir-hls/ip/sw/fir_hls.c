/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "fir_hls.h"

int fir_hls_comprueba(uintptr_t base)
{
    (void)base;
    return 0;   /* el núcleo no tiene registro de identificación */
}

void fir_hls_dispara_ctrl_ap_start(uintptr_t base)
{
    FIR_HLS_REG(base, FIR_HLS_CTRL_OFS) = FIR_HLS_CTRL_AP_START_MSK;
}

uint32_t fir_hls_ctrl_ap_done(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_CTRL_OFS), FIR_HLS_CTRL_AP_DONE);
}

uint32_t fir_hls_ctrl_ap_idle(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_CTRL_OFS), FIR_HLS_CTRL_AP_IDLE);
}

uint32_t fir_hls_ctrl_ap_ready(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_CTRL_OFS), FIR_HLS_CTRL_AP_READY);
}

uint32_t fir_hls_ctrl_auto_restart(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_CTRL_OFS), FIR_HLS_CTRL_AUTO_RESTART);
}

void fir_hls_pon_ctrl_auto_restart(uintptr_t base, uint32_t v)
{
    uint32_t r = FIR_HLS_REG(base, FIR_HLS_CTRL_OFS);   /* un w1c a 1 se borraría */
    FIR_HLS_REG(base, FIR_HLS_CTRL_OFS) = (r & ~FIR_HLS_CTRL_AUTO_RESTART_MSK) | FIR_HLS_PON(FIR_HLS_CTRL_AUTO_RESTART, v);
}

uint32_t fir_hls_ctrl_interrupt(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_CTRL_OFS), FIR_HLS_CTRL_INTERRUPT);
}

uint32_t fir_hls_gie_gie(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_GIE_OFS), FIR_HLS_GIE_GIE);
}

void fir_hls_pon_gie_gie(uintptr_t base, uint32_t v)
{
    uint32_t r = FIR_HLS_REG(base, FIR_HLS_GIE_OFS);   /* un w1c a 1 se borraría */
    FIR_HLS_REG(base, FIR_HLS_GIE_OFS) = (r & ~FIR_HLS_GIE_GIE_MSK) | FIR_HLS_PON(FIR_HLS_GIE_GIE, v);
}

uint32_t fir_hls_ier_ap_done(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_IER_OFS), FIR_HLS_IER_AP_DONE);
}

void fir_hls_pon_ier_ap_done(uintptr_t base, uint32_t v)
{
    uint32_t r = FIR_HLS_REG(base, FIR_HLS_IER_OFS);   /* un w1c a 1 se borraría */
    FIR_HLS_REG(base, FIR_HLS_IER_OFS) = (r & ~FIR_HLS_IER_AP_DONE_MSK) | FIR_HLS_PON(FIR_HLS_IER_AP_DONE, v);
}

uint32_t fir_hls_ier_ap_ready(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_IER_OFS), FIR_HLS_IER_AP_READY);
}

void fir_hls_pon_ier_ap_ready(uintptr_t base, uint32_t v)
{
    uint32_t r = FIR_HLS_REG(base, FIR_HLS_IER_OFS);   /* un w1c a 1 se borraría */
    FIR_HLS_REG(base, FIR_HLS_IER_OFS) = (r & ~FIR_HLS_IER_AP_READY_MSK) | FIR_HLS_PON(FIR_HLS_IER_AP_READY, v);
}

uint32_t fir_hls_isr_ap_done(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_ISR_OFS), FIR_HLS_ISR_AP_DONE);
}

void fir_hls_borra_isr_ap_done(uintptr_t base)
{
    FIR_HLS_REG(base, FIR_HLS_ISR_OFS) = FIR_HLS_ISR_AP_DONE_MSK;
}

uint32_t fir_hls_isr_ap_ready(uintptr_t base)
{
    return FIR_HLS_CAMPO(FIR_HLS_REG(base, FIR_HLS_ISR_OFS), FIR_HLS_ISR_AP_READY);
}

void fir_hls_borra_isr_ap_ready(uintptr_t base)
{
    FIR_HLS_REG(base, FIR_HLS_ISR_OFS) = FIR_HLS_ISR_AP_READY_MSK;
}
