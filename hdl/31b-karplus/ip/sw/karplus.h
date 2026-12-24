/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 31b-karplus: Cuerda de Karplus-Strong. Igual en cualquier procesador: solo cambia la base. */
#ifndef KARPLUS_H
#define KARPLUS_H
#include <stdint.h>

#define KARPLUS_TAMANO 0x10u
#define KARPLUS_ID 0x31B00100u

/* ID: Identificador: 31B, versión 1.0 */
#define KARPLUS_ID_OFS 0x00u
#define KARPLUS_ID_RESET 0x31B00100u

/* PERIODO: Periodo d en muestras (≥ 2): fija la nota */
#define KARPLUS_PERIODO_OFS 0x04u
#define KARPLUS_PERIODO_RESET 0x00000064u
#define KARPLUS_PERIODO_VALOR_POS 0u
#define KARPLUS_PERIODO_VALOR_MSK 0x000003FFu

/* AMORT: Amortiguamiento g, Q0.16 */
#define KARPLUS_AMORT_OFS 0x08u
#define KARPLUS_AMORT_RESET 0x0000FDE8u
#define KARPLUS_AMORT_VALOR_POS 0u
#define KARPLUS_AMORT_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de salida */
#define KARPLUS_ESTADO_OFS 0x0Cu
#define KARPLUS_ESTADO_OCUPACION_POS 0u
#define KARPLUS_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define KARPLUS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define KARPLUS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define KARPLUS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un karplus de esta versión; -1 si no */
int karplus_comprueba(uintptr_t base);
uint32_t karplus_periodo_valor(uintptr_t base);
void karplus_pon_periodo_valor(uintptr_t base, uint32_t v);
uint32_t karplus_amort_valor(uintptr_t base);
void karplus_pon_amort_valor(uintptr_t base, uint32_t v);
uint32_t karplus_estado_ocupacion(uintptr_t base);

#endif
