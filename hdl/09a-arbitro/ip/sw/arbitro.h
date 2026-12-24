/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 09a-arbitro: Árbitro de turno rotatorio de 4 peticionarios. Igual en cualquier procesador: solo cambia la base. */
#ifndef ARBITRO_H
#define ARBITRO_H
#include <stdint.h>

#define ARBITRO_TAMANO 0x10u
#define ARBITRO_ID 0x09A00100u

/* ID: Identificador: 09A, versión 1.0 */
#define ARBITRO_ID_OFS 0x00u
#define ARBITRO_ID_RESET 0x09A00100u

/* CTRL: Control */
#define ARBITRO_CTRL_OFS 0x04u
#define ARBITRO_CTRL_EN_POS 0u
#define ARBITRO_CTRL_EN_MSK 0x00000001u

/* FORMA: Forma del núcleo */
#define ARBITRO_FORMA_OFS 0x08u
#define ARBITRO_FORMA_RESET 0x00000004u
#define ARBITRO_FORMA_N_POS 0u
#define ARBITRO_FORMA_N_MSK 0x000000FFu

/* ESTADO: Concesión de este ciclo */
#define ARBITRO_ESTADO_OFS 0x0Cu
#define ARBITRO_ESTADO_GNT_POS 0u
#define ARBITRO_ESTADO_GNT_MSK 0x0000000Fu

/* acceso: base es la dirección del periférico para el procesador */
#define ARBITRO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ARBITRO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ARBITRO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un arbitro de esta versión; -1 si no */
int arbitro_comprueba(uintptr_t base);
uint32_t arbitro_ctrl_en(uintptr_t base);
void arbitro_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t arbitro_forma_n(uintptr_t base);
uint32_t arbitro_estado_gnt(uintptr_t base);

#endif
