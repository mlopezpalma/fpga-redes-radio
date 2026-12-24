/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 02b-ram: RAM de doble puerto de 1024 × 16 bits. Igual en cualquier procesador: solo cambia la base. */
#ifndef RAM_DP_H
#define RAM_DP_H
#include <stdint.h>

#define RAM_DP_TAMANO 0x10u
#define RAM_DP_ID 0x02B00100u

/* ID: Identificador: 02B, versión 1.0 */
#define RAM_DP_ID_OFS 0x00u
#define RAM_DP_ID_RESET 0x02B00100u

/* PALABRAS: Palabras de la RAM (2^AW) */
#define RAM_DP_PALABRAS_OFS 0x04u
#define RAM_DP_PALABRAS_RESET 0x00000400u
#define RAM_DP_PALABRAS_VALOR_POS 0u
#define RAM_DP_PALABRAS_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de lectura */
#define RAM_DP_ESTADO_OFS 0x08u
#define RAM_DP_ESTADO_OCUPACION_POS 0u
#define RAM_DP_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define RAM_DP_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define RAM_DP_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define RAM_DP_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ram_dp de esta versión; -1 si no */
int ram_dp_comprueba(uintptr_t base);
uint32_t ram_dp_palabras_valor(uintptr_t base);
uint32_t ram_dp_estado_ocupacion(uintptr_t base);

#endif
