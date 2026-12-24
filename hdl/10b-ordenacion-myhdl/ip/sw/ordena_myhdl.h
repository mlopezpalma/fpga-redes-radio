/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 10b-ordenacion-myhdl: Red de ordenación de 8 bytes (MyHDL). Igual en cualquier procesador: solo cambia la base. */
#ifndef ORDENA_MYHDL_H
#define ORDENA_MYHDL_H
#include <stdint.h>

#define ORDENA_MYHDL_TAMANO 0x10u
#define ORDENA_MYHDL_ID 0x10B00100u

/* ID: Identificador: 10B, versión 1.0 */
#define ORDENA_MYHDL_ID_OFS 0x00u
#define ORDENA_MYHDL_ID_RESET 0x10B00100u

/* FORMA: Forma de la red */
#define ORDENA_MYHDL_FORMA_OFS 0x04u
#define ORDENA_MYHDL_FORMA_RESET 0x00000808u
#define ORDENA_MYHDL_FORMA_N_POS 0u
#define ORDENA_MYHDL_FORMA_N_MSK 0x000000FFu
#define ORDENA_MYHDL_FORMA_W_POS 8u
#define ORDENA_MYHDL_FORMA_W_MSK 0x0000FF00u

/* acceso: base es la dirección del periférico para el procesador */
#define ORDENA_MYHDL_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ORDENA_MYHDL_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ORDENA_MYHDL_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ordena_myhdl de esta versión; -1 si no */
int ordena_myhdl_comprueba(uintptr_t base);
uint32_t ordena_myhdl_forma_n(uintptr_t base);
uint32_t ordena_myhdl_forma_w(uintptr_t base);

#endif
