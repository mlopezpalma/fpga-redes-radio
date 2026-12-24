/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 31a-eco: Eco con realimentación. Igual en cualquier procesador: solo cambia la base. */
#ifndef ECO_H
#define ECO_H
#include <stdint.h>

#define ECO_TAMANO 0x10u
#define ECO_ID 0x31A00100u

/* ID: Identificador: 31A, versión 1.0 */
#define ECO_ID_OFS 0x00u
#define ECO_ID_RESET 0x31A00100u

/* RETARDO: Retardo d en muestras (≥ 1) */
#define ECO_RETARDO_OFS 0x04u
#define ECO_RETARDO_RESET 0x00000960u
#define ECO_RETARDO_VALOR_POS 0u
#define ECO_RETARDO_VALOR_MSK 0x00000FFFu

/* GANANCIA: Realimentación g, Q1.15 con signo (reset: 0,5) */
#define ECO_GANANCIA_OFS 0x08u
#define ECO_GANANCIA_RESET 0x00004000u
#define ECO_GANANCIA_VALOR_POS 0u
#define ECO_GANANCIA_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de salida */
#define ECO_ESTADO_OFS 0x0Cu
#define ECO_ESTADO_OCUPACION_POS 0u
#define ECO_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define ECO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ECO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ECO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un eco de esta versión; -1 si no */
int eco_comprueba(uintptr_t base);
uint32_t eco_retardo_valor(uintptr_t base);
void eco_pon_retardo_valor(uintptr_t base, uint32_t v);
uint32_t eco_ganancia_valor(uintptr_t base);
void eco_pon_ganancia_valor(uintptr_t base, uint32_t v);
uint32_t eco_estado_ocupacion(uintptr_t base);

#endif
