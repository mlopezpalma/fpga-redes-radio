/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 13b-axis: Ganancia AXI4-Stream con saturación. Igual en cualquier procesador: solo cambia la base. */
#ifndef GANANCIA_H
#define GANANCIA_H
#include <stdint.h>

#define GANANCIA_TAMANO 0x10u
#define GANANCIA_ID 0x13B00100u

/* ID: Identificador: 13B, versión 1.0 */
#define GANANCIA_ID_OFS 0x00u
#define GANANCIA_ID_RESET 0x13B00100u

/* GANANCIA: Ganancia Q7.8 con signo (256 = 1,0) */
#define GANANCIA_GANANCIA_OFS 0x04u
#define GANANCIA_GANANCIA_RESET 0x00000100u
#define GANANCIA_GANANCIA_VALOR_POS 0u
#define GANANCIA_GANANCIA_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define GANANCIA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define GANANCIA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define GANANCIA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ganancia de esta versión; -1 si no */
int ganancia_comprueba(uintptr_t base);
uint32_t ganancia_ganancia_valor(uintptr_t base);
void ganancia_pon_ganancia_valor(uintptr_t base, uint32_t v);

#endif
