/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 03a-segmentado: Polinomio de grado 4 por Horner (4 segmentos). Igual en cualquier procesador: solo cambia la base. */
#ifndef HORNER_H
#define HORNER_H
#include <stdint.h>

#define HORNER_TAMANO 0x20u
#define HORNER_ID 0x03A00100u

/* ID: Identificador: 03A, versión 1.0 */
#define HORNER_ID_OFS 0x00u
#define HORNER_ID_RESET 0x03A00100u

/* FORMA: Forma del núcleo */
#define HORNER_FORMA_OFS 0x04u
#define HORNER_FORMA_RESET 0x000000F4u
#define HORNER_FORMA_ETAPAS_POS 0u
#define HORNER_FORMA_ETAPAS_MSK 0x0000000Fu
#define HORNER_FORMA_F_POS 4u
#define HORNER_FORMA_F_MSK 0x000001F0u

/* C0: Coeficiente c0 (Q1.15) */
#define HORNER_C0_OFS 0x08u
#define HORNER_C0_VALOR_POS 0u
#define HORNER_C0_VALOR_MSK 0x0000FFFFu

/* C1: Coeficiente c1 (Q1.15) */
#define HORNER_C1_OFS 0x0Cu
#define HORNER_C1_VALOR_POS 0u
#define HORNER_C1_VALOR_MSK 0x0000FFFFu

/* C2: Coeficiente c2 (Q1.15) */
#define HORNER_C2_OFS 0x10u
#define HORNER_C2_VALOR_POS 0u
#define HORNER_C2_VALOR_MSK 0x0000FFFFu

/* C3: Coeficiente c3 (Q1.15) */
#define HORNER_C3_OFS 0x14u
#define HORNER_C3_VALOR_POS 0u
#define HORNER_C3_VALOR_MSK 0x0000FFFFu

/* C4: Coeficiente c4 (Q1.15) */
#define HORNER_C4_OFS 0x18u
#define HORNER_C4_VALOR_POS 0u
#define HORNER_C4_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de salida */
#define HORNER_ESTADO_OFS 0x1Cu
#define HORNER_ESTADO_OCUPACION_POS 0u
#define HORNER_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define HORNER_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define HORNER_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define HORNER_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un horner de esta versión; -1 si no */
int horner_comprueba(uintptr_t base);
uint32_t horner_forma_etapas(uintptr_t base);
uint32_t horner_forma_f(uintptr_t base);
uint32_t horner_c0_valor(uintptr_t base);
void horner_pon_c0_valor(uintptr_t base, uint32_t v);
uint32_t horner_c1_valor(uintptr_t base);
void horner_pon_c1_valor(uintptr_t base, uint32_t v);
uint32_t horner_c2_valor(uintptr_t base);
void horner_pon_c2_valor(uintptr_t base, uint32_t v);
uint32_t horner_c3_valor(uintptr_t base);
void horner_pon_c3_valor(uintptr_t base, uint32_t v);
uint32_t horner_c4_valor(uintptr_t base);
void horner_pon_c4_valor(uintptr_t base, uint32_t v);
uint32_t horner_estado_ocupacion(uintptr_t base);

#endif
