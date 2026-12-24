/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 42a-mezclador-iq: Mezclador IQ con oscilador local. Igual en cualquier procesador: solo cambia la base. */
#ifndef MEZCLADOR_IQ_H
#define MEZCLADOR_IQ_H
#include <stdint.h>

#define MEZCLADOR_IQ_TAMANO 0x10u
#define MEZCLADOR_IQ_ID 0x42A00100u

/* ID: Identificador: 42A, versión 1.0 */
#define MEZCLADOR_IQ_ID_OFS 0x00u
#define MEZCLADOR_IQ_ID_RESET 0x42A00100u

/* CTRL: Control */
#define MEZCLADOR_IQ_CTRL_OFS 0x04u
#define MEZCLADOR_IQ_CTRL_EN_POS 0u
#define MEZCLADOR_IQ_CTRL_EN_MSK 0x00000001u

/* FCW: Palabra de sintonía del oscilador local: f = FCW·f_s/2^32 */
#define MEZCLADOR_IQ_FCW_OFS 0x08u

/* acceso: base es la dirección del periférico para el procesador */
#define MEZCLADOR_IQ_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MEZCLADOR_IQ_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MEZCLADOR_IQ_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mezclador_iq de esta versión; -1 si no */
int mezclador_iq_comprueba(uintptr_t base);
uint32_t mezclador_iq_ctrl_en(uintptr_t base);
void mezclador_iq_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t mezclador_iq_fcw_valor(uintptr_t base);
void mezclador_iq_pon_fcw_valor(uintptr_t base, uint32_t v);

#endif
