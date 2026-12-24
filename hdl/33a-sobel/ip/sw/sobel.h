/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 33a-sobel: Filtro de Sobel. Igual en cualquier procesador: solo cambia la base. */
#ifndef SOBEL_H
#define SOBEL_H
#include <stdint.h>

#define SOBEL_TAMANO 0x10u
#define SOBEL_ID 0x33A00100u

/* ID: Identificador: 33A, versión 1.0 */
#define SOBEL_ID_OFS 0x00u
#define SOBEL_ID_RESET 0x33A00100u

/* ANCHO: Píxeles por línea (ANCHO) */
#define SOBEL_ANCHO_OFS 0x04u
#define SOBEL_ANCHO_RESET 0x00000280u
#define SOBEL_ANCHO_VALOR_POS 0u
#define SOBEL_ANCHO_VALOR_MSK 0x00000FFFu

/* ESTADO: Estado del flujo de salida */
#define SOBEL_ESTADO_OFS 0x08u
#define SOBEL_ESTADO_OCUPACION_POS 0u
#define SOBEL_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define SOBEL_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SOBEL_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SOBEL_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un sobel de esta versión; -1 si no */
int sobel_comprueba(uintptr_t base);
uint32_t sobel_ancho_valor(uintptr_t base);
uint32_t sobel_estado_ocupacion(uintptr_t base);

#endif
