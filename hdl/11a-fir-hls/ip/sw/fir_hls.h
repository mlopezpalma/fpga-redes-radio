/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 11a-fir-hls: FIR de 16 tomas (Vitis HLS). Igual en cualquier procesador: solo cambia la base. */
#ifndef FIR_HLS_H
#define FIR_HLS_H
#include <stdint.h>

#define FIR_HLS_TAMANO 0x10u

/* CTRL: Control signals */
#define FIR_HLS_CTRL_OFS 0x00u
#define FIR_HLS_CTRL_AP_START_POS 0u
#define FIR_HLS_CTRL_AP_START_MSK 0x00000001u
#define FIR_HLS_CTRL_AP_DONE_POS 1u
#define FIR_HLS_CTRL_AP_DONE_MSK 0x00000002u
#define FIR_HLS_CTRL_AP_IDLE_POS 2u
#define FIR_HLS_CTRL_AP_IDLE_MSK 0x00000004u
#define FIR_HLS_CTRL_AP_READY_POS 3u
#define FIR_HLS_CTRL_AP_READY_MSK 0x00000008u
#define FIR_HLS_CTRL_AUTO_RESTART_POS 7u
#define FIR_HLS_CTRL_AUTO_RESTART_MSK 0x00000080u
#define FIR_HLS_CTRL_INTERRUPT_POS 9u
#define FIR_HLS_CTRL_INTERRUPT_MSK 0x00000200u

/* GIE: Global Interrupt Enable Register */
#define FIR_HLS_GIE_OFS 0x04u
#define FIR_HLS_GIE_GIE_POS 0u
#define FIR_HLS_GIE_GIE_MSK 0x00000001u

/* IER: IP Interrupt Enable Register */
#define FIR_HLS_IER_OFS 0x08u
#define FIR_HLS_IER_AP_DONE_POS 0u
#define FIR_HLS_IER_AP_DONE_MSK 0x00000001u
#define FIR_HLS_IER_AP_READY_POS 1u
#define FIR_HLS_IER_AP_READY_MSK 0x00000002u

/* ISR: IP Interrupt Status Register */
#define FIR_HLS_ISR_OFS 0x0Cu
#define FIR_HLS_ISR_AP_DONE_POS 0u
#define FIR_HLS_ISR_AP_DONE_MSK 0x00000001u
#define FIR_HLS_ISR_AP_READY_POS 1u
#define FIR_HLS_ISR_AP_READY_MSK 0x00000002u

/* acceso: base es la dirección del periférico para el procesador */
#define FIR_HLS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define FIR_HLS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define FIR_HLS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un fir_hls de esta versión; -1 si no */
int fir_hls_comprueba(uintptr_t base);
void fir_hls_dispara_ctrl_ap_start(uintptr_t base);
uint32_t fir_hls_ctrl_ap_done(uintptr_t base);
uint32_t fir_hls_ctrl_ap_idle(uintptr_t base);
uint32_t fir_hls_ctrl_ap_ready(uintptr_t base);
uint32_t fir_hls_ctrl_auto_restart(uintptr_t base);
void fir_hls_pon_ctrl_auto_restart(uintptr_t base, uint32_t v);
uint32_t fir_hls_ctrl_interrupt(uintptr_t base);
uint32_t fir_hls_gie_gie(uintptr_t base);
void fir_hls_pon_gie_gie(uintptr_t base, uint32_t v);
uint32_t fir_hls_ier_ap_done(uintptr_t base);
void fir_hls_pon_ier_ap_done(uintptr_t base, uint32_t v);
uint32_t fir_hls_ier_ap_ready(uintptr_t base);
void fir_hls_pon_ier_ap_ready(uintptr_t base, uint32_t v);
uint32_t fir_hls_isr_ap_done(uintptr_t base);
void fir_hls_borra_isr_ap_done(uintptr_t base);
uint32_t fir_hls_isr_ap_ready(uintptr_t base);
void fir_hls_borra_isr_ap_ready(uintptr_t base);

#endif
