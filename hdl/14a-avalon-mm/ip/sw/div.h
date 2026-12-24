/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 14a-avalon-mm: Divisor entero de 32 bits. Igual en cualquier procesador: solo cambia la base. */
#ifndef DIV_H
#define DIV_H
#include <stdint.h>

#define DIV_TAMANO 0x20u
#define DIV_ID 0x14A00100u

/* ID: Identificador: 14A, versión 1.0 */
#define DIV_ID_OFS 0x00u
#define DIV_ID_RESET 0x14A00100u

/* ESTADO: Estado */
#define DIV_ESTADO_OFS 0x04u
#define DIV_ESTADO_OCUPADO_POS 0u
#define DIV_ESTADO_OCUPADO_MSK 0x00000001u
#define DIV_ESTADO_POR_CERO_POS 1u
#define DIV_ESTADO_POR_CERO_MSK 0x00000002u

/* DIVIDENDO: Dividendo */
#define DIV_DIVIDENDO_OFS 0x08u

/* DIVISOR: Divisor; escribirlo lanza la división */
#define DIV_DIVISOR_OFS 0x0Cu

/* COCIENTE: Cociente */
#define DIV_COCIENTE_OFS 0x10u

/* RESTO: Resto */
#define DIV_RESTO_OFS 0x14u

/* acceso: base es la dirección del periférico para el procesador */
#define DIV_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define DIV_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define DIV_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un div de esta versión; -1 si no */
int div_comprueba(uintptr_t base);
uint32_t div_estado_ocupado(uintptr_t base);
uint32_t div_estado_por_cero(uintptr_t base);
uint32_t div_dividendo_valor(uintptr_t base);
void div_pon_dividendo_valor(uintptr_t base, uint32_t v);
uint32_t div_divisor_valor(uintptr_t base);
void div_pon_divisor_valor(uintptr_t base, uint32_t v);
uint32_t div_cociente_valor(uintptr_t base);
uint32_t div_resto_valor(uintptr_t base);

#endif
