/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 43a-nco: NCO de 32 bits con tabla de un cuarto de onda. Igual en cualquier procesador: solo cambia la base. */
#ifndef NCO_H
#define NCO_H
#include <stdint.h>

#define NCO_TAMANO 0x10u
#define NCO_ID 0x43A00100u

/* ID: Identificador: 43A, versión 1.0 */
#define NCO_ID_OFS 0x00u
#define NCO_ID_RESET 0x43A00100u

/* CTRL: Control */
#define NCO_CTRL_OFS 0x04u
#define NCO_CTRL_EN_POS 0u
#define NCO_CTRL_EN_MSK 0x00000001u

/* FCW: Palabra de sintonía: f = FCW·f_clk/2^32 */
#define NCO_FCW_OFS 0x08u

/* acceso: base es la dirección del periférico para el procesador */
#define NCO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define NCO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define NCO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un nco de esta versión; -1 si no */
int nco_comprueba(uintptr_t base);
uint32_t nco_ctrl_en(uintptr_t base);
void nco_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t nco_fcw_valor(uintptr_t base);
void nco_pon_fcw_valor(uintptr_t base, uint32_t v);

#endif
