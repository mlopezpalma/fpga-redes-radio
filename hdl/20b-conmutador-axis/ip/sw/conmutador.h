/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 20b-conmutador-axis: Conmutador AXI4-Stream de 4 a 2. Igual en cualquier procesador: solo cambia la base. */
#ifndef CONMUTADOR_H
#define CONMUTADOR_H
#include <stdint.h>

#define CONMUTADOR_TAMANO 0x10u
#define CONMUTADOR_ID 0x20B00100u

/* ID: Identificador: 20B, versión 1.0 */
#define CONMUTADOR_ID_OFS 0x00u
#define CONMUTADOR_ID_RESET 0x20B00100u

/* CTRL: Modo */
#define CONMUTADOR_CTRL_OFS 0x04u
#define CONMUTADOR_CTRL_COMPARTIDO_POS 0u
#define CONMUTADOR_CTRL_COMPARTIDO_MSK 0x00000001u
#define CONMUTADOR_CTRL_FIJA_POS 1u
#define CONMUTADOR_CTRL_FIJA_MSK 0x00000002u

/* acceso: base es la dirección del periférico para el procesador */
#define CONMUTADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CONMUTADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CONMUTADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un conmutador de esta versión; -1 si no */
int conmutador_comprueba(uintptr_t base);
uint32_t conmutador_ctrl_compartido(uintptr_t base);
void conmutador_pon_ctrl_compartido(uintptr_t base, uint32_t v);
uint32_t conmutador_ctrl_fija(uintptr_t base);
void conmutador_pon_ctrl_fija(uintptr_t base, uint32_t v);

#endif
