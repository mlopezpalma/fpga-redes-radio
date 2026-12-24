/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 47a-costas: Lazo de Costas BPSK y QPSK. Igual en cualquier procesador: solo cambia la base. */
#ifndef COSTAS_H
#define COSTAS_H
#include <stdint.h>

#define COSTAS_TAMANO 0x10u
#define COSTAS_ID 0x47A00100u

/* ID: Identificador: 47A, versión 1.0 */
#define COSTAS_ID_OFS 0x00u
#define COSTAS_ID_RESET 0x47A00100u

/* CTRL: Control */
#define COSTAS_CTRL_OFS 0x04u
#define COSTAS_CTRL_EN_POS 0u
#define COSTAS_CTRL_EN_MSK 0x00000001u
#define COSTAS_CTRL_QPSK_POS 1u
#define COSTAS_CTRL_QPSK_MSK 0x00000002u

/* FCW0: Frecuencia nominal del NCO (palabra de sintonía) */
#define COSTAS_FCW0_OFS 0x08u

/* FREC: Integrador del lazo: corrección de frecuencia estimada, con signo */
#define COSTAS_FREC_OFS 0x0Cu

/* acceso: base es la dirección del periférico para el procesador */
#define COSTAS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define COSTAS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define COSTAS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un costas de esta versión; -1 si no */
int costas_comprueba(uintptr_t base);
uint32_t costas_ctrl_en(uintptr_t base);
void costas_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t costas_ctrl_qpsk(uintptr_t base);
void costas_pon_ctrl_qpsk(uintptr_t base, uint32_t v);
uint32_t costas_fcw0_valor(uintptr_t base);
void costas_pon_fcw0_valor(uintptr_t base, uint32_t v);
uint32_t costas_frec_valor(uintptr_t base);

#endif
