/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 38a-cuadratura: Decodificador de encoder en cuadratura. Igual en cualquier procesador: solo cambia la base. */
#ifndef CUADRATURA_H
#define CUADRATURA_H
#include <stdint.h>

#define CUADRATURA_TAMANO 0x10u
#define CUADRATURA_ID 0x38A00100u

/* ID: Identificador: 38A, versión 1.0 */
#define CUADRATURA_ID_OFS 0x00u
#define CUADRATURA_ID_RESET 0x38A00100u

/* POS: Posición: flancos contados con signo */
#define CUADRATURA_POS_OFS 0x04u

/* ESTADO: Estado */
#define CUADRATURA_ESTADO_OFS 0x08u
#define CUADRATURA_ESTADO_SENTIDO_POS 0u
#define CUADRATURA_ESTADO_SENTIDO_MSK 0x00000001u
#define CUADRATURA_ESTADO_ERR_POS 1u
#define CUADRATURA_ESTADO_ERR_MSK 0x00000002u
#define CUADRATURA_ESTADO_DESB_POS 2u
#define CUADRATURA_ESTADO_DESB_MSK 0x00000004u
#define CUADRATURA_ESTADO_OCUPACION_POS 8u
#define CUADRATURA_ESTADO_OCUPACION_MSK 0x00001F00u

/* acceso: base es la dirección del periférico para el procesador */
#define CUADRATURA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CUADRATURA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CUADRATURA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un cuadratura de esta versión; -1 si no */
int cuadratura_comprueba(uintptr_t base);
uint32_t cuadratura_pos_valor(uintptr_t base);
uint32_t cuadratura_estado_sentido(uintptr_t base);
uint32_t cuadratura_estado_err(uintptr_t base);
uint32_t cuadratura_estado_desb(uintptr_t base);
void cuadratura_borra_estado_desb(uintptr_t base);
uint32_t cuadratura_estado_ocupacion(uintptr_t base);

#endif
