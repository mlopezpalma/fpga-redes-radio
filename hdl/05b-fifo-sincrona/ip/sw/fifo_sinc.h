/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 05b-fifo-sincrona: FIFO síncrona de 512 palabras. Igual en cualquier procesador: solo cambia la base. */
#ifndef FIFO_SINC_H
#define FIFO_SINC_H
#include <stdint.h>

#define FIFO_SINC_TAMANO 0x10u
#define FIFO_SINC_ID 0x05B00100u

/* ID: Identificador: 05B, versión 1.0 */
#define FIFO_SINC_ID_OFS 0x00u
#define FIFO_SINC_ID_RESET 0x05B00100u

/* PROFUNDIDAD: Palabras de la FIFO (2^AW) */
#define FIFO_SINC_PROFUNDIDAD_OFS 0x04u
#define FIFO_SINC_PROFUNDIDAD_RESET 0x00000200u
#define FIFO_SINC_PROFUNDIDAD_VALOR_POS 0u
#define FIFO_SINC_PROFUNDIDAD_VALOR_MSK 0x0000FFFFu

/* OCUPACION: Palabras en la FIFO del núcleo */
#define FIFO_SINC_OCUPACION_OFS 0x08u
#define FIFO_SINC_OCUPACION_VALOR_POS 0u
#define FIFO_SINC_OCUPACION_VALOR_MSK 0x000003FFu

/* ESTADO: Banderas */
#define FIFO_SINC_ESTADO_OFS 0x0Cu
#define FIFO_SINC_ESTADO_VACIA_POS 0u
#define FIFO_SINC_ESTADO_VACIA_MSK 0x00000001u
#define FIFO_SINC_ESTADO_LLENA_POS 1u
#define FIFO_SINC_ESTADO_LLENA_MSK 0x00000002u
#define FIFO_SINC_ESTADO_SALIDA_POS 8u
#define FIFO_SINC_ESTADO_SALIDA_MSK 0x00000700u

/* acceso: base es la dirección del periférico para el procesador */
#define FIFO_SINC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define FIFO_SINC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define FIFO_SINC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un fifo_sinc de esta versión; -1 si no */
int fifo_sinc_comprueba(uintptr_t base);
uint32_t fifo_sinc_profundidad_valor(uintptr_t base);
uint32_t fifo_sinc_ocupacion_valor(uintptr_t base);
uint32_t fifo_sinc_estado_vacia(uintptr_t base);
uint32_t fifo_sinc_estado_llena(uintptr_t base);
uint32_t fifo_sinc_estado_salida(uintptr_t base);

#endif
