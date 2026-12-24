/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 33b-mediana: Filtro de mediana 3 × 3. Igual en cualquier procesador: solo cambia la base. */
#ifndef MEDIANA_H
#define MEDIANA_H
#include <stdint.h>

#define MEDIANA_TAMANO 0x10u
#define MEDIANA_ID 0x33B00100u

/* ID: Identificador: 33B, versión 1.0 */
#define MEDIANA_ID_OFS 0x00u
#define MEDIANA_ID_RESET 0x33B00100u

/* ANCHO: Píxeles por línea (ANCHO) */
#define MEDIANA_ANCHO_OFS 0x04u
#define MEDIANA_ANCHO_RESET 0x00000280u
#define MEDIANA_ANCHO_VALOR_POS 0u
#define MEDIANA_ANCHO_VALOR_MSK 0x00000FFFu

/* ESTADO: Estado del flujo de salida */
#define MEDIANA_ESTADO_OFS 0x08u
#define MEDIANA_ESTADO_OCUPACION_POS 0u
#define MEDIANA_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define MEDIANA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MEDIANA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MEDIANA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mediana de esta versión; -1 si no */
int mediana_comprueba(uintptr_t base);
uint32_t mediana_ancho_valor(uintptr_t base);
uint32_t mediana_estado_ocupacion(uintptr_t base);

#endif
