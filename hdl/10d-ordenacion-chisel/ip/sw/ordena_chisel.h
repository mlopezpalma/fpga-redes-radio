/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 10d-ordenacion-chisel: Red de ordenación de 8 bytes (Chisel). Igual en cualquier procesador: solo cambia la base. */
#ifndef ORDENA_CHISEL_H
#define ORDENA_CHISEL_H
#include <stdint.h>

#define ORDENA_CHISEL_TAMANO 0x10u
#define ORDENA_CHISEL_ID 0x10D00100u

/* ID: Identificador: 10D, versión 1.0 */
#define ORDENA_CHISEL_ID_OFS 0x00u
#define ORDENA_CHISEL_ID_RESET 0x10D00100u

/* FORMA: Forma de la red */
#define ORDENA_CHISEL_FORMA_OFS 0x04u
#define ORDENA_CHISEL_FORMA_RESET 0x00000808u
#define ORDENA_CHISEL_FORMA_N_POS 0u
#define ORDENA_CHISEL_FORMA_N_MSK 0x000000FFu
#define ORDENA_CHISEL_FORMA_W_POS 8u
#define ORDENA_CHISEL_FORMA_W_MSK 0x0000FF00u

/* acceso: base es la dirección del periférico para el procesador */
#define ORDENA_CHISEL_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ORDENA_CHISEL_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ORDENA_CHISEL_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ordena_chisel de esta versión; -1 si no */
int ordena_chisel_comprueba(uintptr_t base);
uint32_t ordena_chisel_forma_n(uintptr_t base);
uint32_t ordena_chisel_forma_w(uintptr_t base);

#endif
