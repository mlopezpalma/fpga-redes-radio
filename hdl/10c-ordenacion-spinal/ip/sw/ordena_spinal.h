/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 10c-ordenacion-spinal: Red de ordenación de 8 bytes (SpinalHDL). Igual en cualquier procesador: solo cambia la base. */
#ifndef ORDENA_SPINAL_H
#define ORDENA_SPINAL_H
#include <stdint.h>

#define ORDENA_SPINAL_TAMANO 0x10u
#define ORDENA_SPINAL_ID 0x10C00100u

/* ID: Identificador: 10C, versión 1.0 */
#define ORDENA_SPINAL_ID_OFS 0x00u
#define ORDENA_SPINAL_ID_RESET 0x10C00100u

/* FORMA: Forma de la red */
#define ORDENA_SPINAL_FORMA_OFS 0x04u
#define ORDENA_SPINAL_FORMA_RESET 0x00000808u
#define ORDENA_SPINAL_FORMA_N_POS 0u
#define ORDENA_SPINAL_FORMA_N_MSK 0x000000FFu
#define ORDENA_SPINAL_FORMA_W_POS 8u
#define ORDENA_SPINAL_FORMA_W_MSK 0x0000FF00u

/* acceso: base es la dirección del periférico para el procesador */
#define ORDENA_SPINAL_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ORDENA_SPINAL_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ORDENA_SPINAL_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ordena_spinal de esta versión; -1 si no */
int ordena_spinal_comprueba(uintptr_t base);
uint32_t ordena_spinal_forma_n(uintptr_t base);
uint32_t ordena_spinal_forma_w(uintptr_t base);

#endif
