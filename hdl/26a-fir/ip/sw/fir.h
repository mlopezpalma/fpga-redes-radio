/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 26a-fir: FIR transpuesto de 41 tomas. Igual en cualquier procesador: solo cambia la base. */
#ifndef FIR_H
#define FIR_H
#include <stdint.h>

#define FIR_TAMANO 0x10u
#define FIR_ID 0x26A00100u

/* ID: Identificador: 26A, versión 1.0 */
#define FIR_ID_OFS 0x00u
#define FIR_ID_RESET 0x26A00100u

/* TOMAS: Tomas del filtro (N) */
#define FIR_TOMAS_OFS 0x04u
#define FIR_TOMAS_RESET 0x00000029u
#define FIR_TOMAS_VALOR_POS 0u
#define FIR_TOMAS_VALOR_MSK 0x000000FFu

/* ESTADO: Estado del flujo de salida */
#define FIR_ESTADO_OFS 0x08u
#define FIR_ESTADO_OCUPACION_POS 0u
#define FIR_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define FIR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define FIR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define FIR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un fir de esta versión; -1 si no */
int fir_comprueba(uintptr_t base);
uint32_t fir_tomas_valor(uintptr_t base);
uint32_t fir_estado_ocupacion(uintptr_t base);

#endif
