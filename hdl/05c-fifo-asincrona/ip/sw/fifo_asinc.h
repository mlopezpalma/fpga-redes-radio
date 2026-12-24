/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 05c-fifo-asincrona: FIFO asíncrona de 32 palabras. Igual en cualquier procesador: solo cambia la base. */
#ifndef FIFO_ASINC_H
#define FIFO_ASINC_H
#include <stdint.h>

#define FIFO_ASINC_TAMANO 0x10u
#define FIFO_ASINC_ID 0x05C00100u

/* ID: Identificador: 05C, versión 1.0 */
#define FIFO_ASINC_ID_OFS 0x00u
#define FIFO_ASINC_ID_RESET 0x05C00100u

/* PROFUNDIDAD: Palabras de la FIFO (2^AW) */
#define FIFO_ASINC_PROFUNDIDAD_OFS 0x04u
#define FIFO_ASINC_PROFUNDIDAD_RESET 0x00000020u
#define FIFO_ASINC_PROFUNDIDAD_VALOR_POS 0u
#define FIFO_ASINC_PROFUNDIDAD_VALOR_MSK 0x0000FFFFu

/* ESTADO: Banderas, sincronizadas al reloj del bus */
#define FIFO_ASINC_ESTADO_OFS 0x08u
#define FIFO_ASINC_ESTADO_LLENA_POS 0u
#define FIFO_ASINC_ESTADO_LLENA_MSK 0x00000001u
#define FIFO_ASINC_ESTADO_VACIA_POS 1u
#define FIFO_ASINC_ESTADO_VACIA_MSK 0x00000002u

/* acceso: base es la dirección del periférico para el procesador */
#define FIFO_ASINC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define FIFO_ASINC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define FIFO_ASINC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un fifo_asinc de esta versión; -1 si no */
int fifo_asinc_comprueba(uintptr_t base);
uint32_t fifo_asinc_profundidad_valor(uintptr_t base);
uint32_t fifo_asinc_estado_llena(uintptr_t base);
uint32_t fifo_asinc_estado_vacia(uintptr_t base);

#endif
