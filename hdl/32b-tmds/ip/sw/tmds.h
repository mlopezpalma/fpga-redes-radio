/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 32b-tmds: Codificador TMDS de un canal. Igual en cualquier procesador: solo cambia la base. */
#ifndef TMDS_H
#define TMDS_H
#include <stdint.h>

#define TMDS_TAMANO 0x10u
#define TMDS_ID 0x32B00100u

/* ID: Identificador: 32B, versión 1.0 */
#define TMDS_ID_OFS 0x00u
#define TMDS_ID_RESET 0x32B00100u

/* CTRL: Control */
#define TMDS_CTRL_OFS 0x04u
#define TMDS_CTRL_EN_POS 0u
#define TMDS_CTRL_EN_MSK 0x00000001u

/* acceso: base es la dirección del periférico para el procesador */
#define TMDS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define TMDS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define TMDS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un tmds de esta versión; -1 si no */
int tmds_comprueba(uintptr_t base);
uint32_t tmds_ctrl_en(uintptr_t base);
void tmds_pon_ctrl_en(uintptr_t base, uint32_t v);

#endif
