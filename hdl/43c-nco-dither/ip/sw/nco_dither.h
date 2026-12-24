/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 43c-nco-dither: NCO de 32 bits con dither de fase. Igual en cualquier procesador: solo cambia la base. */
#ifndef NCO_DITHER_H
#define NCO_DITHER_H
#include <stdint.h>

#define NCO_DITHER_TAMANO 0x10u
#define NCO_DITHER_ID 0x43C00100u

/* ID: Identificador: 43C, versión 1.0 */
#define NCO_DITHER_ID_OFS 0x00u
#define NCO_DITHER_ID_RESET 0x43C00100u

/* CTRL: Control */
#define NCO_DITHER_CTRL_OFS 0x04u
#define NCO_DITHER_CTRL_EN_POS 0u
#define NCO_DITHER_CTRL_EN_MSK 0x00000001u

/* FCW: Palabra de sintonía: f = FCW·f_clk/2^32 */
#define NCO_DITHER_FCW_OFS 0x08u

/* acceso: base es la dirección del periférico para el procesador */
#define NCO_DITHER_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define NCO_DITHER_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define NCO_DITHER_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un nco_dither de esta versión; -1 si no */
int nco_dither_comprueba(uintptr_t base);
uint32_t nco_dither_ctrl_en(uintptr_t base);
void nco_dither_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t nco_dither_fcw_valor(uintptr_t base);
void nco_dither_pon_fcw_valor(uintptr_t base, uint32_t v);

#endif
