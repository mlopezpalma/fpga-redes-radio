/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 43b-cordic: CORDIC segmentado en modo rotación. Igual en cualquier procesador: solo cambia la base. */
#ifndef CORDIC_H
#define CORDIC_H
#include <stdint.h>

#define CORDIC_TAMANO 0x10u
#define CORDIC_ID 0x43B00100u

/* ID: Identificador: 43B, versión 1.0 */
#define CORDIC_ID_OFS 0x00u
#define CORDIC_ID_RESET 0x43B00100u

/* ETAPAS: Microrrotaciones (ITER); la latencia es ITER + 2 */
#define CORDIC_ETAPAS_OFS 0x04u
#define CORDIC_ETAPAS_RESET 0x00000010u
#define CORDIC_ETAPAS_VALOR_POS 0u
#define CORDIC_ETAPAS_VALOR_MSK 0x000000FFu

/* ESTADO: Estado del flujo de salida */
#define CORDIC_ESTADO_OFS 0x08u
#define CORDIC_ESTADO_OCUPACION_POS 0u
#define CORDIC_ESTADO_OCUPACION_MSK 0x0000003Fu
#define CORDIC_ESTADO_DESB_POS 8u
#define CORDIC_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define CORDIC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CORDIC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CORDIC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un cordic de esta versión; -1 si no */
int cordic_comprueba(uintptr_t base);
uint32_t cordic_etapas_valor(uintptr_t base);
uint32_t cordic_estado_ocupacion(uintptr_t base);
uint32_t cordic_estado_desb(uintptr_t base);
void cordic_borra_estado_desb(uintptr_t base);

#endif
